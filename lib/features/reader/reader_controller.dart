import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../bootstrap/app_graph.dart';
import '../../bootstrap/providers.dart';
import '../../domain/errors.dart';
import '../../domain/models/book.dart';
import '../../domain/models/library.dart';
import '../../domain/models/reader_settings.dart';
import '../../reader/layout/position_restorer.dart';
import '../../reader/layout/reader_layout_spec.dart';
import '../../reader/layout/reader_paginator.dart';
import '../../domain/models/chapter.dart';
import '../../reader/nav/chapter_navigator.dart';
import '../../reader/ui/text_measurer.dart';
import '../../reader/ui/tts/tts_controller.dart';

/// 阅读器状态控制器（ChangeNotifier，不参与跨页数据流）。
///
/// 职责：章节加载/分页、翻页与边界、进度保存与恢复、覆盖层状态、
/// TTS 与阅读设置联动。
class ReaderController extends ChangeNotifier {
  ReaderController({
    required this.graph,
    required this.bookId,
    this.initialChapterId,
    this.initialAnchor,
    this.initialAnchorIsContentIndex = false,
  });

  final AppGraph graph;
  final String bookId;
  final String? initialChapterId;

  /// 从书签/笔记进入时的精确定位（优先于上次阅读进度）。
  final ProgressAnchor? initialAnchor;

  /// [initialAnchor.paragraphIndex] 是否为「正文块下标」。
  ///
  /// 书签存的是排版块下标（可直接用）；划线存的是正文块下标，
  /// 有合成标题块时需 +1，因此要等分页完成后再换算。
  final bool initialAnchorIsContentIndex;

  // ---------------------------------------------------------------------------
  // 状态
  // ---------------------------------------------------------------------------

  Book? book;
  Catalog? catalog;
  ChapterContent? chapter;
  PaginatedChapter? paginated;

  bool loading = true;
  String? error;

  int chapterIndex = 0;
  int pageIndex = 0;

  bool menuOpen = false;
  bool catalogOpen = false;
  bool settingsOpen = false;
  bool commentsOpen = false;
  bool moreSettingsOpen = false;

  bool ttsActive = false;
  TtsController? tts;

  double bookProgress = 0;

  Map<int, List<({int start, int end})>> highlightRanges = const {};

  // 长按选段
  int? selectedBlockIndex;
  String selectedText = '';
  Offset? selectedGlobalPosition;

  bool autoReadActive = false;
  Timer? _autoReadTimer;

  int _generation = 0;
  bool _disposed = false;
  bool _saving = false;
  bool _restorePromptShown = false;

  // ---------------------------------------------------------------------------
  // 派生状态
  // ---------------------------------------------------------------------------

  bool get anyOverlayOpen =>
      menuOpen || catalogOpen || settingsOpen || commentsOpen;

  String get currentChapterTitle =>
      chapter?.title ?? catalog?.chapterAt(chapterIndex)?.title ?? '';

  double get chapterProgress {
    final p = paginated;
    if (p == null || p.pageCount == 0) return 0;
    return ((pageIndex + 1) / p.pageCount).clamp(0.0, 1.0);
  }

  int get totalChapters => catalog?.totalChapters ?? 0;

  // ---------------------------------------------------------------------------
  // 加载
  // ---------------------------------------------------------------------------

  Future<void> load() async {
    loading = true;
    error = null;
    _notify();
    try {
      book = (await graph.books.detail(bookId)).book;
      final catalogResult = await graph.chapters.catalog(bookId);
      catalog = catalogResult;
      if (catalogResult.chapters.isEmpty) {
        error = '本书暂无章节';
        loading = false;
        _notify();
        return;
      }

      var targetChapterId = initialChapterId ?? initialAnchor?.chapterId;
      var anchor = initialAnchor;
      if (targetChapterId == null) {
        final progress = await graph.progress.load(bookId);
        if (progress != null) {
          targetChapterId = progress.chapterId;
          anchor = ProgressAnchor(
            chapterId: progress.chapterId,
            paragraphIndex: progress.paragraphIndex,
            charOffsetInParagraph: progress.charOffsetInParagraph,
            lineInParagraphOffset: progress.lineInParagraphOffset,
            charOffsetInChapter: progress.charOffsetInChapter,
            pageIndex: progress.pageIndex,
            layoutFingerprint: progress.layoutFingerprint,
          );
        }
      }
      final index = targetChapterId == null
          ? 0
          : catalogResult.indexOfChapterId(targetChapterId);
      chapterIndex = index < 0 ? 0 : index;
      await _loadChapter(anchor: anchor);
      loading = false;
      _notify();
      _maybeRestorePrompt();
    } on DataError catch (e) {
      error = e.userMessage;
      loading = false;
      _notify();
    } catch (e) {
      error = '加载失败：$e';
      loading = false;
      _notify();
    }
  }

  Future<void> _loadChapter({ProgressAnchor? anchor, int? page}) async {
    final meta = catalog?.chapterAt(chapterIndex);
    if (meta == null) return;
    final generation = ++_generation;
    final content =
        await graph.chapters.chapter(bookId, meta.chapterId);
    if (generation != _generation || _disposed) return;
    chapter = content;

    final settings = graph.settings.readReader();
    final paginatedChapter = await paginate(content, settings);
    if (generation != _generation || _disposed) return;
    paginated = paginatedChapter;

    if (page != null) {
      pageIndex = page.clamp(0, paginatedChapter.pageCount - 1);
    } else if (anchor != null && anchor.chapterId == content.chapterId) {
      // 正文块下标 → 排版块下标（合成标题时 +1）。
      final resolved = initialAnchorIsContentIndex && anchor == initialAnchor
          ? anchor.copyWith(
              paragraphIndex: paginatedChapter.paginationBlockIndexOf(
                anchor.paragraphIndex,
              ),
            )
          : anchor;
      final restored = paginatedChapter.positionRestorer().restore(
            resolved,
            paginatedChapter.fingerprint,
          );
      pageIndex = restored.pageIndex;
      if (restored.fallback == AnchorFallback.chapterStart &&
          !_restorePromptShown) {
        _restorePromptShown = true;
        _pendingRestoreNotice = '排版已变化，未能精确定位，已回到本章开头';
      }
    } else {
      // 锚点属于其他章节（跨章跳转/上一章）时从本章开头开始，
      // 不能拿别的章节的段落下标去恢复。
      pageIndex = 0;
    }
    await _loadHighlights();
    _computeBookProgress();
    _notify();
  }

  String? _pendingRestoreNotice;
  String? consumeRestoreNotice() {
    final notice = _pendingRestoreNotice;
    _pendingRestoreNotice = null;
    return notice;
  }

  /// 分页（真实字体测量）。
  Future<PaginatedChapter> paginate(
    ChapterContent content,
    ReaderSettings settings,
  ) async {
    final widthDp = _viewportWidthDp ?? 411.43;
    final heightDp = _viewportHeightDp ?? 914.29;
    final dpr = _devicePixelRatio ?? 2.625;
    final spec = ReaderLayoutSpec(
      fontSizeDp: settings.fontSizeDp,
      fontFamilyKey: settings.fontName,
      lineSpacingMode: settings.lineSpacingMode,
      pageMarginMode: settings.pageMarginMode,
      viewportWidthPx: (widthDp * dpr).round(),
      viewportHeightPx: (heightDp * dpr).round(),
      density: dpr,
      // 分页内容盒 = 可用高度 − 顶栏 − 页脚。顶栏与页脚是 Flutter 布局的一部分，
      // 不包含在 SafeArea 之外的系统栏里，必须显式扣除。
      topInsetPx: ReaderTypography.topInsetPx(dpr),
      bottomInsetPx: ReaderTypography.bottomInsetPx(dpr),
      justify: settings.justify,
      contentVersion: 1,
    );
    final measurer = TextPainterCharMeasurer(
      TextStyle(
        fontSize: spec.fontSizePx.toDouble(),
        fontFamily: settings.fontName.isEmpty ? null : settings.fontName,
        height: 1.0,
      ),
    );
    final paginator = ReaderPaginator(measurer);
    return paginator.paginate(content, spec);
  }

  double? _viewportWidthDp;
  double? _viewportHeightDp;
  double? _devicePixelRatio;

  /// 由 UI 在 build 时注入真实可用尺寸（已扣除系统栏），避免控制器依赖 BuildContext。
  void updateViewport({
    required double widthDp,
    required double heightDp,
    required double devicePixelRatio,
  }) {
    if (widthDp <= 0 || heightDp <= 0) return;
    final changed = _viewportWidthDp != widthDp ||
        _viewportHeightDp != heightDp ||
        _devicePixelRatio != devicePixelRatio;
    _viewportWidthDp = widthDp;
    _viewportHeightDp = heightDp;
    _devicePixelRatio = devicePixelRatio;
    if (changed && paginated != null) {
      repaginate();
    }
  }

  /// 设置变化后重排，并保持当前阅读位置。
  Future<void> repaginate() async {
    final content = chapter;
    if (content == null) return;
    final anchor = paginated?.anchorOf(pageIndex);
    final settings = graph.settings.readReader();
    final generation = ++_generation;
    final result = await paginate(content, settings);
    if (generation != _generation || _disposed) return;
    paginated = result;
    if (anchor != null) {
      final restored = result.positionRestorer().restore(
            anchor,
            result.fingerprint,
          );
      pageIndex = restored.pageIndex;
    }
    _notify();
  }

  // ---------------------------------------------------------------------------
  // 翻页
  // ---------------------------------------------------------------------------

  Future<void> turnPage(TurnDirection direction) async {
    final p = paginated;
    final c = catalog;
    if (p == null || c == null) return;
    final result = ChapterNavigator.turn(
      direction: direction,
      currentChapterIndex: chapterIndex,
      currentPageIndex: pageIndex,
      pageCount: p.pageCount,
      totalChapters: c.totalChapters,
    );
    switch (result) {
      case SameChapter(:final pageIndex):
        this.pageIndex = pageIndex;
        _notify();
        saveProgress();
      case NextChapter(:final chapterIndex):
        await goToChapter(chapterIndex, page: 0);
      case PreviousChapter(:final chapterIndex):
        await goToChapter(chapterIndex, page: -1);
      case Boundary(:final message):
        _showToast(message);
    }
  }

  Future<void> goToChapter(int index, {int page = 0}) async {
    final c = catalog;
    if (c == null) return;
    if (index < 0 || index >= c.totalChapters) return;
    await saveProgress(force: true);
    chapterIndex = index;
    pageIndex = 0;
    _notify();
    try {
      await _loadChapter(page: page < 0 ? null : page);
      if (page < 0 && paginated != null) {
        pageIndex = paginated!.pageCount - 1;
        _notify();
      }
      await saveProgress(force: true);
      await _recordHistory();
    } on DataError catch (e) {
      error = e.userMessage;
      _notify();
    }
  }

  Future<void> prevChapter() => goToChapter(chapterIndex - 1, page: -1);

  Future<void> nextChapter() => goToChapter(chapterIndex + 1, page: 0);

  void jumpToRatio(double ratio) {
    final p = paginated;
    if (p == null || p.pageCount == 0) return;
    pageIndex = (ratio * (p.pageCount - 1)).round().clamp(0, p.pageCount - 1);
    _notify();
    saveProgress();
  }

  // ---------------------------------------------------------------------------
  // 进度
  // ---------------------------------------------------------------------------

  Future<void> saveProgress({bool force = false}) async {
    final p = paginated;
    final content = chapter;
    final c = catalog;
    if (p == null || content == null || c == null) return;
    if (_saving && !force) return;
    final anchor = p.anchorOf(pageIndex);
    if (anchor == null) return;
    _saving = true;
    try {
      final progress = ReadingProgress(
        bookId: bookId,
        chapterId: content.chapterId,
        chapterIndex: chapterIndex,
        pageIndex: pageIndex,
        paragraphIndex: anchor.paragraphIndex,
        lineInParagraphOffset: anchor.lineInParagraphOffset,
        charOffsetInParagraph: anchor.charOffsetInParagraph,
        charOffsetInChapter: anchor.charOffsetInChapter,
        bookPageProgress: bookProgress,
        chapterProgressRate: chapterProgress,
        layoutFingerprint: p.fingerprint,
        bookType: 0,
        genreType: 0,
        updateState: 'local',
        msTimestamp: DateTime.now().millisecondsSinceEpoch,
        deviceId: graph.appSettings.deviceId,
      );
      graph.progress.update(progress);
      if (force) await graph.progress.flush();
      await graph.shelf.touchLastRead(
        bookId: bookId,
        chapterTitle: content.title,
        progress: bookProgress,
      );
    } finally {
      _saving = false;
    }
  }

  void _computeBookProgress() {
    final c = catalog;
    if (c == null || c.totalChapters == 0) {
      bookProgress = 0;
      return;
    }
    bookProgress =
        ((chapterIndex + chapterProgress) / c.totalChapters).clamp(0.0, 1.0);
  }

  Future<void> _recordHistory() async {
    final b = book;
    final content = chapter;
    if (b == null || content == null) return;
    await graph.shelf.recordHistory(
      book: b,
      chapterTitle: content.title,
      pageInfoJson:
          '{"chapterIndex":$chapterIndex,"pageIndex":$pageIndex}',
    );
  }

  // ---------------------------------------------------------------------------
  // 覆盖层
  // ---------------------------------------------------------------------------

  void toggleMenu() {
    menuOpen = !menuOpen;
    if (!menuOpen) {
      catalogOpen = false;
      settingsOpen = false;
      commentsOpen = false;
    }
    _notify();
  }

  void closeMenu() {
    menuOpen = false;
    _notify();
  }

  void openCatalog() {
    catalogOpen = true;
    _notify();
  }

  void closeCatalog() {
    catalogOpen = false;
    _notify();
  }

  void openSettings() {
    settingsOpen = true;
    _notify();
  }

  void closeSettings() {
    settingsOpen = false;
    moreSettingsOpen = false;
    _notify();
  }

  void openMoreSettings() {
    moreSettingsOpen = true;
    _notify();
  }

  void openComments() {
    commentsOpen = true;
    _notify();
  }

  void closeComments() {
    commentsOpen = false;
    _notify();
  }

  void closeTopOverlay() {
    if (commentsOpen) {
      closeComments();
    } else if (settingsOpen) {
      closeSettings();
    } else if (catalogOpen) {
      closeCatalog();
    } else if (menuOpen) {
      closeMenu();
    }
  }

  Future<void> toggleNight(WidgetRef ref) async {
    final settings = ref.read(readerSettingsProvider);
    final target = settings.isNightTheme ? settings.dayThemeId : settings.darkThemeId;
    await ref.read(readerSettingsProvider.notifier).setTheme(target);
    _notify();
  }

  // ---------------------------------------------------------------------------
  // 设置联动
  // ---------------------------------------------------------------------------

  /// 设置变更回调：写入设置后按需重排 / 处理常亮。
  Future<void> Function(ReaderSettings) updateSettings(WidgetRef ref) {
    return (settings) async {
      final previous = ref.read(readerSettingsProvider);
      await ref.read(readerSettingsProvider.notifier).update(settings);
      final layoutChanged = previous.fontSizeDp != settings.fontSizeDp ||
          previous.lineSpacingMode != settings.lineSpacingMode ||
          previous.pageMarginMode != settings.pageMarginMode ||
          previous.justify != settings.justify ||
          previous.fontName != settings.fontName;
      if (layoutChanged) {
        await repaginate();
      }
      if (settings.keepScreenOn) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
      _notify();
    };
  }

  // ---------------------------------------------------------------------------
  // 书签 / 划线
  // ---------------------------------------------------------------------------

  Future<void> addBookmark() async {
    final p = paginated;
    final content = chapter;
    if (p == null || content == null) return;
    final anchor = p.anchorOf(pageIndex);
    if (anchor == null) return;
    final snippet = _snippetAt(anchor);
    await graph.annotations.addBookmark(
      bookId: bookId,
      chapterId: content.chapterId,
      chapterIndex: chapterIndex,
      chapterTitle: content.title,
      paragraphIndex: anchor.paragraphIndex,
      charOffsetInParagraph: anchor.charOffsetInParagraph,
      snippet: snippet,
    );
    _showToast('已添加书签');
    _notify();
  }

  String _snippetAt(ProgressAnchor anchor) {
    final content = chapter;
    if (content == null) return '';
    final blockIndex = anchor.paragraphIndex;
    final contentIndex = paginated?.contentBlockIndexOf(blockIndex);
    if (contentIndex == null || contentIndex < 0 ||
        contentIndex >= content.blocks.length) {
      return '';
    }
    final text = content.blocks[contentIndex].text;
    final start = anchor.charOffsetInParagraph.clamp(0, text.length);
    final end = (start + 40).clamp(0, text.length);
    return text.substring(start, end);
  }

  Future<void> _loadHighlights() async {
    final content = chapter;
    if (content == null) return;
    final items =
        await graph.annotations.highlightsOfChapter(bookId, content.chapterId);
    final map = <int, List<({int start, int end})>>{};
    for (final h in items) {
      final blockIndex = (paginated?.paginationBlockIndexOf(h.paragraphIndex)) ??
          h.paragraphIndex;
      map.putIfAbsent(blockIndex, () => []).add((
        start: h.startOffset,
        end: h.endOffset,
      ));
    }
    highlightRanges = map;
  }

  // ---------------------------------------------------------------------------
  // TTS
  // ---------------------------------------------------------------------------

  Future<void> toggleTts(WidgetRef ref) async {
    if (ttsActive) {
      await tts?.stop();
      ttsActive = false;
      _notify();
      return;
    }
    final content = chapter;
    if (content == null) return;
    tts = TtsController();
    final ok = await tts!.init();
    if (!ok) {
      _showToast('当前设备不支持语音朗读');
      return;
    }
    ttsActive = true;
    _notify();
    // startBlock 是正文块下标，不是页码；从当前页页首块开始朗读。
    final startBlock = _contentBlockOfPage(pageIndex);
    await tts!.speakChapter(
      content,
      startBlock: startBlock,
      onBlock: (block) {
        // 朗读跟随：把页面切到对应段落。
        final targetPage = _pageOfBlock(block);
        if (targetPage != null && targetPage != pageIndex) {
          pageIndex = targetPage;
          _notify();
        }
      },
      onComplete: () {
        ttsActive = false;
        _notify();
      },
      onError: (message) {
        ttsActive = false;
        _notify();
        _showToast('语音朗读失败：设备缺少可用语音包或引擎不可用');
        debugPrint('ReaderController: TTS 失败：$message');
      },
    );
  }

  /// 页首对应的正文块下标（用于 TTS 起点）。
  int _contentBlockOfPage(int index) {
    final p = paginated;
    if (p == null || p.pages.isEmpty) return 0;
    final page = p.pages[index.clamp(0, p.pages.length - 1)];
    final contentIndex = p.contentBlockIndexOf(page.topBlockIndex);
    return contentIndex ?? 0;
  }

  int? _pageOfBlock(int blockIndex) {
    final p = paginated;
    if (p == null) return null;
    for (final page in p.pages) {
      for (final line in page.lines) {
        if (line.blockIndex == blockIndex) return page.pageIndex;
      }
      if (page.isImagePage && page.topBlockIndex == blockIndex) {
        return page.pageIndex;
      }
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // 长按选段 / 划线 / 笔记
  // ---------------------------------------------------------------------------

  /// 选中一行文本。
  ///
  /// [charStart]/[charEnd] 是相对所在块正文的偏移，划线时直接落库，
  /// 不再用 `indexOf` 反查（同一段出现重复文字时会定位到错误位置）。
  void selectLine(
    int blockIndex,
    String text,
    Offset globalPosition, {
    int charStart = -1,
    int charEnd = -1,
  }) {
    selectedBlockIndex = blockIndex;
    selectedText = text;
    selectedGlobalPosition = globalPosition;
    _selectedCharStart = charStart;
    _selectedCharEnd = charEnd;
    _notify();
  }

  int _selectedCharStart = -1;
  int _selectedCharEnd = -1;

  void clearSelection() {
    selectedBlockIndex = null;
    selectedText = '';
    selectedGlobalPosition = null;
    _selectedCharStart = -1;
    _selectedCharEnd = -1;
    _notify();
  }

  Future<void> highlightSelection({int colorIndex = 0, String note = ''}) async {
    final content = chapter;
    final blockIndex = selectedBlockIndex;
    if (content == null || blockIndex == null) return;
    final contentIndex = paginated?.contentBlockIndexOf(blockIndex);
    if (contentIndex == null) return;
    final block = content.contentBlocksSafe(contentIndex);
    if (block == null) return;
    final text = selectedText.isEmpty ? block.text : selectedText;
    final int start;
    final int end;
    if (_selectedCharStart >= 0 &&
        _selectedCharEnd > _selectedCharStart &&
        _selectedCharEnd <= block.text.length) {
      start = _selectedCharStart;
      end = _selectedCharEnd;
    } else {
      final index = block.text.indexOf(text);
      start = index < 0 ? 0 : index;
      end = index < 0 ? text.length : index + text.length;
    }
    await graph.annotations.addHighlight(
      bookId: bookId,
      chapterId: content.chapterId,
      chapterIndex: chapterIndex,
      chapterTitle: content.title,
      paragraphIndex: contentIndex,
      startOffset: start,
      endOffset: end,
      text: text,
      colorIndex: colorIndex,
      note: note,
    );
    clearSelection();
    await _loadHighlights();
    _notify();
  }

  String get selectedSnippet => selectedText;

  // ---------------------------------------------------------------------------
  // 自动阅读
  // ---------------------------------------------------------------------------

  void toggleAutoRead(int seconds) {
    if (autoReadActive) {
      _autoReadTimer?.cancel();
      autoReadActive = false;
    } else {
      autoReadActive = true;
      _autoReadTimer?.cancel();
      _autoReadTimer = Timer.periodic(Duration(seconds: seconds), (_) async {
        await turnPage(TurnDirection.next);
      });
    }
    _notify();
  }

  // ---------------------------------------------------------------------------
  // 提示
  // ---------------------------------------------------------------------------

  final StreamController<String> _toasts = StreamController<String>.broadcast();
  Stream<String> get toasts => _toasts.stream;

  void _showToast(String message) {
    if (!_toasts.isClosed) _toasts.add(message);
  }

  void _maybeRestorePrompt() {
    // 首次进入时给出恢复提示（仅当跨章恢复且页码不为 0）。
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    // 退出时强制落库；数据库可能已随应用关闭，失败不影响退出流程。
    unawaited(
      saveProgress(force: true).catchError((Object e) {
        debugPrint('ReaderController: 退出保存进度失败：$e');
      }),
    );
    unawaited(tts?.stop() ?? Future<void>.value());
    _autoReadTimer?.cancel();
    _toasts.close();
    super.dispose();
  }
}
