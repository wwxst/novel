import '../../domain/models/chapter.dart';
import '../layout/cjk_text_breaker.dart';
import '../layout/page_composer.dart';
import '../layout/pagination_types.dart';
import '../layout/position_restorer.dart';
import '../layout/reader_layout_spec.dart';

/// 一章的分页结果（排版引擎输出，UI 只读）。
class PaginatedChapter {
  PaginatedChapter({
    required this.chapter,
    required this.spec,
    required this.blocks,
    required this.pages,
    required this.blockStartOffsets,
    required this.titleText,
    required this.titleBlockIndex,
    required this.syntheticTitleBlock,
  });

  final ChapterContent chapter;
  final ReaderLayoutSpec spec;
  final List<ComposedBlock> blocks;
  final List<PageSlice> pages;
  final List<int> blockStartOffsets;
  final String? titleText;
  final int? titleBlockIndex;
  final bool syntheticTitleBlock;

  String get fingerprint => spec.layoutFingerprint;

  int get pageCount => pages.length;

  bool get isEmpty => pages.isEmpty;

  PositionRestorer positionRestorer() =>
      PositionRestorer(pages, blockStartOffsets);

  ProgressAnchor? anchorOf(int pageIndex) => positionRestorer().anchorOf(
        pageIndex,
        chapterId: chapter.chapterId,
        chapterIndex: chapter.chapterIndex,
        fingerprint: fingerprint,
      );

  /// 正文块下标 → 排版块下标（合成标题时 +1）。
  int paginationBlockIndexOf(int contentBlockIndex) =>
      contentBlockIndex + (syntheticTitleBlock ? 1 : 0);

  /// 排版块下标 → 正文块下标；标题块/越界返回 null。
  int? contentBlockIndexOf(int paginationBlockIndex) {
    final offset = syntheticTitleBlock ? 1 : 0;
    final index = paginationBlockIndex - offset;
    return index >= 0 && index < chapter.blocks.length ? index : null;
  }

  ContentBlock? contentBlockAt(int paginationBlockIndex) {
    final index = contentBlockIndexOf(paginationBlockIndex);
    return index == null ? null : chapter.blocks[index];
  }

  /// 图片页对应的图片块（非图片页返回 null）。
  ContentBlock? imageBlockOf(PageSlice page) {
    if (!page.isImagePage) return null;
    return contentBlockAt(page.topBlockIndex);
  }

  @override
  String toString() =>
      'PaginatedChapter(${chapter.chapterId}, pages=$pageCount, '
      'fp=${fingerprint.substring(0, 8)})';
}

/// 排版引擎：`ChapterContent` → 断行 → 装页 → [PaginatedChapter]。
class ReaderPaginator {
  ReaderPaginator(this.measurer);

  final CharWidthMeasurer measurer;

  PaginatedChapter paginate(
    ChapterContent chapter,
    ReaderLayoutSpec spec, {
    bool Function()? isActive,
  }) {
    final composed = _buildComposedBlocks(chapter, spec, isActive);
    final composer = PageComposer(spec.toPaginationParams());
    final pages = composer.compose(composed.blocks, isActive: isActive);
    return PaginatedChapter(
      chapter: chapter,
      spec: spec,
      blocks: composed.blocks,
      pages: pages,
      blockStartOffsets: composed.blockStartOffsets,
      titleText: composed.titleText,
      titleBlockIndex: composed.titleBlockIndex,
      syntheticTitleBlock: composed.syntheticTitleBlock,
    );
  }

  _Composed _buildComposedBlocks(
    ChapterContent chapter,
    ReaderLayoutSpec spec,
    bool Function()? isActive,
  ) {
    if (isActive != null && !isActive()) throw const PaginationCancelled();
    final content = chapter.blocks;
    final hasTitleBlock = content.isNotEmpty &&
        content.first.kind == BlockKind.title;
    final breaker = CjkTextBreaker(measurer);
    final blocks = <ComposedBlock>[];
    final textLengths = <int>[];

    String? titleText;
    int? titleBlockIndex;
    final syntheticTitle = !hasTitleBlock && chapter.title.trim().isNotEmpty;

    if (syntheticTitle) {
      titleText = chapter.title;
      titleBlockIndex = 0;
      blocks.add(const ComposedBlock(
        blockIndex: 0,
        kind: BlockKindRef.title,
        lines: [],
      ));
      textLengths.add(chapter.title.length);
    }

    final offset = syntheticTitle ? 1 : 0;
    for (var contentIndex = 0; contentIndex < content.length; contentIndex++) {
      if (isActive != null && !isActive()) {
        throw const PaginationCancelled();
      }
      final block = content[contentIndex];
      final blockIndex = contentIndex + offset;
      switch (block.kind) {
        case BlockKind.title:
          titleText = block.text;
          titleBlockIndex = blockIndex;
          blocks.add(ComposedBlock(
            blockIndex: blockIndex,
            kind: BlockKindRef.title,
            lines: const [],
          ));
          textLengths.add(block.textLength);
        case BlockKind.paragraph:
          final lines = breaker.breakBlock(
            text: block.text,
            blockIndex: blockIndex,
            contentWidthPx: spec.contentWidthPx.toDouble(),
            firstLineIndentPx: spec.firstLineIndentPx.toDouble(),
            isActive: isActive,
          );
          blocks.add(ComposedBlock(
            blockIndex: blockIndex,
            kind: BlockKindRef.paragraph,
            lines: lines,
          ));
          textLengths.add(block.textLength);
        case BlockKind.quote:
          final lines = breaker.breakBlock(
            text: block.text,
            blockIndex: blockIndex,
            contentWidthPx: spec.contentWidthPx.toDouble(),
            firstLineIndentPx: 0,
            isActive: isActive,
          );
          blocks.add(ComposedBlock(
            blockIndex: blockIndex,
            kind: BlockKindRef.quote,
            lines: lines,
          ));
          textLengths.add(block.textLength);
        case BlockKind.image:
          blocks.add(ComposedBlock(
            blockIndex: blockIndex,
            kind: BlockKindRef.image,
            lines: const [],
          ));
          textLengths.add(0);
      }
    }

    final offsets = <int>[];
    var running = 0;
    for (var i = 0; i < blocks.length; i++) {
      offsets.add(running);
      running += textLengths[i];
    }
    offsets.add(running);

    return _Composed(
      blocks: blocks,
      blockStartOffsets: offsets,
      titleText: titleText,
      titleBlockIndex: titleBlockIndex,
      syntheticTitleBlock: syntheticTitle,
    );
  }
}

class _Composed {
  const _Composed({
    required this.blocks,
    required this.blockStartOffsets,
    required this.titleText,
    required this.titleBlockIndex,
    required this.syntheticTitleBlock,
  });

  final List<ComposedBlock> blocks;
  final List<int> blockStartOffsets;
  final String? titleText;
  final int? titleBlockIndex;
  final bool syntheticTitleBlock;
}
