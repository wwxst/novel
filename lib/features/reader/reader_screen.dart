import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../bootstrap/providers.dart';
import '../../design/tokens.dart';
import '../../domain/models/reader_settings.dart';
import '../../reader/layout/position_restorer.dart';
import '../../reader/layout/reader_layout_spec.dart';
import '../../reader/layout/reader_paginator.dart';
import '../../domain/models/chapter.dart';
import '../../reader/nav/chapter_navigator.dart';
import '../../reader/ui/panels/catalog_sheet.dart';
import 'panels/comments_sheet.dart';
import '../../reader/ui/panels/reader_menu.dart';
import '../../reader/ui/panels/settings_sheet.dart';
import '../../reader/ui/selection/selection_overlay.dart';
import '../../platform/text_mirror/text_mirror.dart';
import '../../reader/ui/pager.dart';
import '../../reader/ui/text_mirror.dart';
import 'reader_controller.dart';

/// 阅读器主页面。
///
/// 负责：章节加载 → 分页 → 页面绘制 → 翻页/进度保存/设置/目录/TTS/书签。
class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({
    super.key,
    required this.bookId,
    this.initialChapterId,
    this.initialAnchor,
    this.initialAnchorIsContentIndex = false,
  });

  final String bookId;
  final String? initialChapterId;

  /// 从书签/笔记跳转时的精确位置（优先于上次阅读进度）。
  final ProgressAnchor? initialAnchor;

  /// 锚点的段落下标是否为正文块下标（划线是，书签不是）。
  final bool initialAnchorIsContentIndex;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen>
    with WidgetsBindingObserver {
  late final ReaderController _controller;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey();
  final String? mirrorViewType = registerTextMirrorView();
  StreamSubscription<String>? _toastSub;

  @override
  void initState() {
    super.initState();
    _controller = ReaderController(
      graph: ref.read(appGraphProvider),
      bookId: widget.bookId,
      initialChapterId: widget.initialChapterId,
      initialAnchor: widget.initialAnchor,
      initialAnchorIsContentIndex: widget.initialAnchorIsContentIndex,
    );
    _controller.addListener(_onControllerChanged);
    _toastSub = _controller.toasts.listen((message) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    });
    WidgetsBinding.instance.addObserver(this);
    _controller.load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _toastSub?.cancel();
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    WakelockPlus.disable();
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _controller.saveProgress(force: true);
    }
  }

  Future<void> _showNoteDialog(ReaderThemePalette palette) async {
    final note = await showDialog<String>(
      context: context,
      builder: (_) => const _NoteDialog(),
    );
    if (note != null && note.isNotEmpty) {
      await _controller.highlightSelection(note: note);
    }
  }

  Future<void> _handleTurn(int delta) async {
    if (delta == 0) {
      _controller.toggleMenu();
      return;
    }
    await _controller.turnPage(delta > 0 ? TurnDirection.next : TurnDirection.prev);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(readerSettingsProvider);
    final palette = ReaderThemes.palette(settings.themeId);
    final catalog = _controller.catalog;
    final paginated = _controller.paginated;
    final highlights = _controller.highlightRanges;

    return PopScope(
      canPop: !_controller.anyOverlayOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _controller.closeTopOverlay();
      },
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: palette.background,
        body: SafeArea(
          // 用 LayoutBuilder 拿到「扣除系统栏后」的真实可用尺寸，
          // 分页与绘制共用同一份几何，避免内容盒与画布不一致。
          child: LayoutBuilder(
            builder: (context, constraints) {
              _controller.updateViewport(
                widthDp: constraints.maxWidth,
                heightDp: constraints.maxHeight,
                devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
              );
              return _buildBody(
                settings: settings,
                palette: palette,
                catalog: catalog,
                paginated: paginated,
                highlights: highlights,
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildBody({
    required ReaderSettings settings,
    required ReaderThemePalette palette,
    required Catalog? catalog,
    required PaginatedChapter? paginated,
    required Map<int, List<({int start, int end})>> highlights,
  }) {
    if (_controller.loading) {
      return Center(
        child: CircularProgressIndicator(color: palette.highlight),
      );
    }
    if (_controller.error != null) {
      return _ReaderErrorState(
        message: _controller.error!,
        palette: palette,
        onRetry: _controller.load,
        onBack: () => Navigator.of(context).maybePop(),
      );
    }
    if (catalog == null || paginated == null) {
      return _ReaderErrorState(
        message: '章节内容为空',
        palette: palette,
        onRetry: _controller.load,
        onBack: () => Navigator.of(context).maybePop(),
      );
    }

    return Stack(
      children: [
        Column(
          children: [
            _ReaderTopBar(
              palette: palette,
              title: _controller.book?.name ?? '',
              chapterTitle: _controller.currentChapterTitle,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              // 正文区域与排版内容盒等高（不含页脚），页脚单独占位，
              // 避免大字号时最后一行被页脚遮挡。
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ReaderPager(
                      paginated: paginated,
                      pageIndex: _controller.pageIndex,
                      palette: palette,
                      settings: settings,
                      highlights: highlights,
                      onTurn: _handleTurn,
                      onLongPressLine:
                          (blockIndex, text, position, charStart, charEnd) =>
                              _controller.selectLine(
                                blockIndex,
                                text,
                                position,
                                charStart: charStart,
                                charEnd: charEnd,
                              ),
                    ),
                  ),
                  // Web：整章 DOM 文本镜像（Ctrl+F/选择/复制/读屏）。
                  // 视觉透明、不拦截手势；非 Web 平台返回 null。
                  if (mirrorViewType != null)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Opacity(
                          opacity: 0.01,
                          child: buildTextMirrorView(
                            viewType: mirrorViewType,
                            text: chapterMirrorText(paginated),
                            fontSize: settings.fontSizeDp.toDouble(),
                            lineHeight: 1.6,
                            color: palette.text,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            _ReaderFooter(
              palette: palette,
              pageIndex: _controller.pageIndex,
              pageCount: paginated.pageCount,
              chapterProgress: _controller.chapterProgress,
              settings: settings,
              onPrevChapter: () => _controller.prevChapter(),
              onNextChapter: () => _controller.nextChapter(),
              onProgressChanged: (ratio) => _controller.jumpToRatio(ratio),
            ),
          ],
        ),
        if (_controller.menuOpen)
          ReaderMenu(
            palette: palette,
            settings: settings,
            chapterTitle: _controller.currentChapterTitle,
            pageIndex: _controller.pageIndex,
            pageCount: paginated.pageCount,
            bookProgress: _controller.bookProgress,
            onClose: _controller.closeMenu,
            onOpenCatalog: _controller.openCatalog,
            onOpenSettings: _controller.openSettings,
            onOpenComments: _controller.openComments,
            onToggleNight: () => _controller.toggleNight(ref),
            onPrevChapter: _controller.prevChapter,
            onNextChapter: _controller.nextChapter,
            onBookmark: _controller.addBookmark,
            onToggleTts: () => _controller.toggleTts(ref),
            ttsActive: _controller.ttsActive,
            onToggleAutoRead: () =>
                _controller.toggleAutoRead(settings.autoReadSeconds > 0
                    ? settings.autoReadSeconds
                    : 5),
            autoReadActive: _controller.autoReadActive,
          ),
        if (_controller.catalogOpen)
          CatalogSheet(
            palette: palette,
            catalog: catalog,
            currentChapterIndex: _controller.chapterIndex,
            onSelect: _controller.goToChapter,
            onClose: _controller.closeCatalog,
          ),
        if (_controller.settingsOpen)
          SettingsSheet(
            palette: palette,
            settings: settings,
            onClose: _controller.closeSettings,
            onChanged: _controller.updateSettings(ref),
            onOpenMore: _controller.openMoreSettings,
          ),
        if (_controller.selectedBlockIndex != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 24,
            child: Center(
              child: SelectionActionBar(
                palette: palette,
                onHighlight: () => _controller.highlightSelection(),
                onCopy: () {
                  Clipboard.setData(
                    ClipboardData(text: _controller.selectedSnippet),
                  );
                  _controller.clearSelection();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('已复制')),
                  );
                },
                onNote: () => _showNoteDialog(palette),
                onDismiss: _controller.clearSelection,
              ),
            ),
          ),
        if (_controller.commentsOpen)
          CommentsSheet(
            bookId: widget.bookId,
            palette: palette,
            onClose: _controller.closeComments,
          ),
      ],
    );
  }
}

class _ReaderTopBar extends StatelessWidget {
  const _ReaderTopBar({
    required this.palette,
    required this.title,
    required this.chapterTitle,
    required this.onBack,
  });

  final ReaderThemePalette palette;
  final String title;
  final String chapterTitle;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: ReaderTypography.topBarHeightDp,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.space12),
        child: Row(
          children: [
            GestureDetector(
              onTap: onBack,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.all(AppTokens.space8),
                child: Icon(
                  Icons.arrow_back_ios_new,
                  size: 16,
                  color: palette.textSecondary,
                ),
              ),
            ),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: palette.textSecondary, fontSize: 13),
              ),
            ),
            Text(
              chapterTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: palette.textSecondary, fontSize: 13),
            ),
            const SizedBox(width: AppTokens.space8),
          ],
        ),
      ),
    );
  }
}

class _ReaderFooter extends StatelessWidget {
  const _ReaderFooter({
    required this.palette,
    required this.pageIndex,
    required this.pageCount,
    required this.chapterProgress,
    required this.settings,
    required this.onPrevChapter,
    required this.onNextChapter,
    required this.onProgressChanged,
  });

  final ReaderThemePalette palette;
  final int pageIndex;
  final int pageCount;
  final double chapterProgress;
  final ReaderSettings settings;
  final VoidCallback onPrevChapter;
  final VoidCallback onNextChapter;
  final ValueChanged<double> onProgressChanged;

  @override
  Widget build(BuildContext context) {
    final percent = (chapterProgress * 100).clamp(0, 100).toStringAsFixed(1);
    return SizedBox(
      height: ReaderTypography.bottomBarHeightDp,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.space16),
        child: Row(
          children: [
            Text(
              '${pageIndex + 1}/$pageCount',
              style: TextStyle(color: palette.textSecondary, fontSize: 12),
            ),
            const SizedBox(width: AppTokens.space8),
            Text(
              '$percent%',
              style: TextStyle(color: palette.textSecondary, fontSize: 12),
            ),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 2,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 5,
                  ),
                  overlayShape: SliderComponentShape.noOverlay,
                  activeTrackColor: palette.highlight,
                  inactiveTrackColor: palette.textSecondary.withValues(
                    alpha: 0.2,
                  ),
                  thumbColor: palette.highlight,
                ),
                child: Slider(
                  value: chapterProgress.clamp(0.0, 1.0),
                  onChanged: onProgressChanged,
                ),
              ),
            ),
            Text(
              '全书',
              style: TextStyle(color: palette.textSecondary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReaderErrorState extends StatelessWidget {
  const _ReaderErrorState({
    required this.message,
    required this.palette,
    required this.onRetry,
    required this.onBack,
  });

  final String message;
  final ReaderThemePalette palette;
  final VoidCallback onRetry;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.menu_book_outlined, size: 48, color: palette.textSecondary),
          const SizedBox(height: AppTokens.space16),
          Text(message, style: TextStyle(color: palette.textSecondary)),
          const SizedBox(height: AppTokens.space16),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton(
                onPressed: onRetry,
                child: const Text('重试'),
              ),
              const SizedBox(width: AppTokens.space12),
              TextButton(
                onPressed: onBack,
                child: const Text('返回'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 添加笔记对话框：控制器归本 State 所有，避免退场动画期间提前释放。
class _NoteDialog extends StatefulWidget {
  const _NoteDialog();

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('添加笔记'),
      content: TextField(
        controller: _controller,
        maxLines: 4,
        autofocus: true,
        decoration: const InputDecoration(hintText: '写下你的想法…'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('保存'),
        ),
      ],
    );
  }
}
