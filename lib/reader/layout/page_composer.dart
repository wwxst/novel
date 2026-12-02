import 'pagination_types.dart';

/// 装页器（纯 Dart）：把已完成断行的块装箱成 [PageSlice] 列表。
///
/// 规则与 Android 参考工程 `PageComposer.kt` 一致：
/// 1. 章标题独占当前页顶部，且每章第一页必从标题起；
/// 2. 页内 y 从 0 开始，每放一行 `y += linePitch`；跨段先 `y += paragraphGap`
///    （页首第一条段默认不加段间距）；
/// 3. `y + linePitch > contentHeight` → 换页，严格按行断页，段落可跨页；
/// 4. 图片块 break-before/after: always → 独占一页；
/// 5. 支持通过 [isActive] 取消。
class PageComposer {
  PageComposer(this.params);

  final PaginationParams params;

  List<PageSlice> compose(
    List<ComposedBlock> blocks, {
    bool Function()? isActive,
  }) {
    final pages = <PageSlice>[];
    final pageLines = <BreakedLine>[];
    final pageTops = <double>[];
    var topBlockIndex = 0;
    var topCharOffsetInBlock = 0;
    var y = 0;
    int? previousBlockIndex;
    var lastBlockWasTitle = false;
    var pageOpen = false;
    var pageIsImage = false;

    void flush() {
      if (!pageOpen) return;
      pages.add(PageSlice(
        pageIndex: pages.length,
        topBlockIndex: topBlockIndex,
        topCharOffsetInBlock: topCharOffsetInBlock,
        lines: List.unmodifiable(pageLines),
        lineTops: List.unmodifiable(pageTops),
        usedHeightPx: y,
        isImagePage: pageIsImage,
      ));
      pageLines.clear();
      pageTops.clear();
      y = 0;
      pageOpen = false;
      pageIsImage = false;
    }

    void openPage(int blockIndex, int charOffset) {
      pageOpen = true;
      topBlockIndex = blockIndex;
      topCharOffsetInBlock = charOffset;
    }

    for (final block in blocks) {
      if (isActive != null && !isActive()) throw const PaginationCancelled();

      if (block.kind == BlockKindRef.image && params.imageBreakAlways) {
        flush();
        pages.add(PageSlice(
          pageIndex: pages.length,
          topBlockIndex: block.blockIndex,
          topCharOffsetInBlock: 0,
          lines: const [],
          usedHeightPx: y,
          isImagePage: true,
        ));
        previousBlockIndex = block.blockIndex;
        lastBlockWasTitle = false;
        continue;
      }

      if (block.kind == BlockKindRef.title) {
        // 章标题独占当前页顶部：先结束上一页
        flush();
        openPage(block.blockIndex, 0);
        y = params.titleBlockHeightPx;
        previousBlockIndex = block.blockIndex;
        lastBlockWasTitle = true;
      }

      for (final line in block.lines) {
        while (true) {
          if (isActive != null && !isActive()) {
            throw const PaginationCancelled();
          }
          final isPageStart = !pageOpen;
          if (isPageStart) {
            openPage(line.blockIndex, line.charStart);
            if (params.addParagraphGapAtPageTop &&
                previousBlockIndex != null &&
                previousBlockIndex != line.blockIndex) {
              y = params.paragraphGapPx;
            }
          }

          // 标题块高度已包含「标题 → 正文首段」的间距，
          // 因此紧随标题的段落不再额外加 paragraphGap，避免双重间距。
          final gap = (!isPageStart &&
                  block.kind != BlockKindRef.title &&
                  !lastBlockWasTitle &&
                  previousBlockIndex != null &&
                  previousBlockIndex != line.blockIndex)
              ? params.paragraphGapPx
              : 0;

          if (!isPageStart &&
              y + gap + params.linePitchPx > params.contentHeightPx) {
            // 放不下：结束当前页，重试同一行
            flush();
            continue;
          }

          y += gap;
          pageLines.add(line);
          pageTops.add(y.toDouble());
          y += params.linePitchPx;
          previousBlockIndex = line.blockIndex;
          lastBlockWasTitle = block.kind == BlockKindRef.title;
          break;
        }
      }
    }
    flush();
    return pages;
  }
}
