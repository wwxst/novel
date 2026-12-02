import 'pagination_types.dart';

/// 进度锚点（跨排版可用的内容坐标）。
///
/// 层级：chapterId → blockIndex → charOffsetInBlock，charOffsetInChapter 为兜底；
/// pageIndex 只在 layoutFingerprint 相同时可用于「直接跳页」。
class ProgressAnchor {
  const ProgressAnchor({
    required this.chapterId,
    required this.paragraphIndex,
    required this.charOffsetInParagraph,
    this.lineInParagraphOffset = 0,
    this.charOffsetInChapter = 0,
    this.pageIndex = 0,
    this.layoutFingerprint = '',
  });

  final String chapterId;
  final int paragraphIndex;
  final int charOffsetInParagraph;
  final int lineInParagraphOffset;
  final int charOffsetInChapter;
  final int pageIndex;
  final String layoutFingerprint;

  Map<String, dynamic> toJson() => {
        'chapterId': chapterId,
        'paragraphIndex': paragraphIndex,
        'charOffsetInParagraph': charOffsetInParagraph,
        'lineInParagraphOffset': lineInParagraphOffset,
        'charOffsetInChapter': charOffsetInChapter,
        'pageIndex': pageIndex,
        'layoutFingerprint': layoutFingerprint,
      };

  factory ProgressAnchor.fromJson(Map<String, dynamic> json) => ProgressAnchor(
        chapterId: json['chapterId'] as String? ?? '',
        paragraphIndex: (json['paragraphIndex'] as num?)?.toInt() ?? 0,
        charOffsetInParagraph:
            (json['charOffsetInParagraph'] as num?)?.toInt() ?? 0,
        lineInParagraphOffset:
            (json['lineInParagraphOffset'] as num?)?.toInt() ?? 0,
        charOffsetInChapter:
            (json['charOffsetInChapter'] as num?)?.toInt() ?? 0,
        pageIndex: (json['pageIndex'] as num?)?.toInt() ?? 0,
        layoutFingerprint: json['layoutFingerprint'] as String? ?? '',
      );

  ProgressAnchor copyWith({
    String? chapterId,
    int? paragraphIndex,
    int? charOffsetInParagraph,
    int? lineInParagraphOffset,
    int? charOffsetInChapter,
    int? pageIndex,
    String? layoutFingerprint,
  }) =>
      ProgressAnchor(
        chapterId: chapterId ?? this.chapterId,
        paragraphIndex: paragraphIndex ?? this.paragraphIndex,
        charOffsetInParagraph:
            charOffsetInParagraph ?? this.charOffsetInParagraph,
        lineInParagraphOffset:
            lineInParagraphOffset ?? this.lineInParagraphOffset,
        charOffsetInChapter: charOffsetInChapter ?? this.charOffsetInChapter,
        pageIndex: pageIndex ?? this.pageIndex,
        layoutFingerprint: layoutFingerprint ?? this.layoutFingerprint,
      );
}

/// 位置恢复的回退原因。
enum AnchorFallback {
  none,
  fingerprintMismatch,
  pageDrift,
  paragraphOutOfRange,
  chapterStart,
  emptyLayout,
}

/// 位置恢复结果。
class RestoredPosition {
  const RestoredPosition({
    required this.pageIndex,
    required this.lineIndexInPage,
    required this.usedFastPath,
    required this.fallback,
  });

  final int pageIndex;
  final int lineIndexInPage;
  final bool usedFastPath;
  final AnchorFallback fallback;

  @override
  String toString() =>
      'RestoredPosition(page=$pageIndex, line=$lineIndexInPage, '
      'fast=$usedFastPath, fallback=${fallback.name})';
}

/// 位置恢复器：把 [ProgressAnchor] 解析成新排版下的页号/页内行号。
///
/// 顺序：
/// 1. 指纹一致且页号命中 → 快路径；
/// 2. 否则按 (paragraphIndex, charOffsetInParagraph) 定位；
/// 3. 段落越界 → 回退 charOffsetInChapter；
/// 4. 仍失败 → 章首（页 0）。
class PositionRestorer {
  PositionRestorer(this.pages, this.blockStartOffsets);

  final List<PageSlice> pages;
  final List<int> blockStartOffsets;

  /// 按 (段, 段内字符) 定位页号与页内行号；定位失败返回 null。
  (int, int)? locate(int paragraphIndex, int charOffsetInParagraph) {
    if (paragraphIndex < 0 || paragraphIndex >= blockStartOffsets.length) {
      return null;
    }
    (int, int)? lastLineOfBlock;
    for (final page in pages) {
      // 图片页没有行，用块锚点直接命中，避免图片页位置被错误回退到章首。
      if (page.isImagePage && page.topBlockIndex == paragraphIndex) {
        return (page.pageIndex, 0);
      }
      for (var lineInPage = 0; lineInPage < page.lines.length; lineInPage++) {
        final line = page.lines[lineInPage];
        if (line.blockIndex != paragraphIndex) continue;
        lastLineOfBlock = (page.pageIndex, lineInPage);
        if (charOffsetInParagraph >= line.charStart &&
            charOffsetInParagraph < line.charEnd) {
          return (page.pageIndex, lineInPage);
        }
      }
    }
    return lastLineOfBlock;
  }

  /// 用章内字符偏移兜底定位；失败返回 null。
  (int, int)? locateByChapterCharOffset(int charOffsetInChapter) {
    if (charOffsetInChapter < 0) return null;
    (int, int)? lastLine;
    var totalEnd = 0;
    for (final page in pages) {
      for (var lineInPage = 0; lineInPage < page.lines.length; lineInPage++) {
        final line = page.lines[lineInPage];
        final blockStart = line.blockIndex < blockStartOffsets.length
            ? blockStartOffsets[line.blockIndex]
            : 0;
        final globalStart = blockStart + line.charStart;
        final globalEnd = blockStart + line.charEnd;
        lastLine = (page.pageIndex, lineInPage);
        totalEnd = globalEnd;
        if (charOffsetInChapter >= globalStart && charOffsetInChapter < globalEnd) {
          return (page.pageIndex, lineInPage);
        }
      }
    }
    return (lastLine != null && charOffsetInChapter == totalEnd)
        ? lastLine
        : null;
  }

  /// 恢复位置。
  RestoredPosition restore(ProgressAnchor anchor, String newFingerprint) {
    if (pages.isEmpty) {
      return const RestoredPosition(
        pageIndex: 0,
        lineIndexInPage: 0,
        usedFastPath: false,
        fallback: AnchorFallback.emptyLayout,
      );
    }
    final paragraphValid =
        anchor.paragraphIndex >= 0 &&
        anchor.paragraphIndex < blockStartOffsets.length;
    final located = paragraphValid
        ? locate(anchor.paragraphIndex, anchor.charOffsetInParagraph)
        : null;
    if (located != null) {
      final (pageIndex, lineIndex) = located;
      final sameFingerprint = anchor.layoutFingerprint == newFingerprint;
      if (sameFingerprint && pageIndex == anchor.pageIndex) {
        return RestoredPosition(
          pageIndex: pageIndex,
          lineIndexInPage: lineIndex,
          usedFastPath: true,
          fallback: AnchorFallback.none,
        );
      }
      return RestoredPosition(
        pageIndex: pageIndex,
        lineIndexInPage: lineIndex,
        usedFastPath: false,
        fallback: sameFingerprint
            ? AnchorFallback.pageDrift
            : AnchorFallback.fingerprintMismatch,
      );
    }
    final byChapter =
        locateByChapterCharOffset(anchor.charOffsetInChapter);
    if (byChapter != null) {
      return RestoredPosition(
        pageIndex: byChapter.$1,
        lineIndexInPage: byChapter.$2,
        usedFastPath: false,
        fallback: paragraphValid
            ? AnchorFallback.chapterStart
            : AnchorFallback.paragraphOutOfRange,
      );
    }
    return const RestoredPosition(
      pageIndex: 0,
      lineIndexInPage: 0,
      usedFastPath: false,
      fallback: AnchorFallback.chapterStart,
    );
  }

  /// 由页号反推锚点（翻页写进度时使用；取页首行）。
  ProgressAnchor? anchorOf(
    int pageIndex, {
    required String chapterId,
    required int chapterIndex,
    required String fingerprint,
  }) {
    if (pageIndex < 0 || pageIndex >= pages.length) return null;
    final page = pages[pageIndex];
    final firstLine = page.lines.isNotEmpty ? page.lines.first : null;
    if (firstLine == null) {
      final blockStart = page.topBlockIndex < blockStartOffsets.length
          ? blockStartOffsets[page.topBlockIndex]
          : 0;
      return ProgressAnchor(
        chapterId: chapterId,
        paragraphIndex: page.topBlockIndex,
        charOffsetInParagraph: page.topCharOffsetInBlock,
        charOffsetInChapter: blockStart + page.topCharOffsetInBlock,
        pageIndex: pageIndex,
        layoutFingerprint: fingerprint,
      );
    }
    final blockStart = firstLine.blockIndex < blockStartOffsets.length
        ? blockStartOffsets[firstLine.blockIndex]
        : 0;
    return ProgressAnchor(
      chapterId: chapterId,
      paragraphIndex: firstLine.blockIndex,
      charOffsetInParagraph: firstLine.charStart,
      lineInParagraphOffset: firstLine.lineIndexInBlock,
      charOffsetInChapter: blockStart + firstLine.charStart,
      pageIndex: pageIndex,
      layoutFingerprint: fingerprint,
    );
  }
}
