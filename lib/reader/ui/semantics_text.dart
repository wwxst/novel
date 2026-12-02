import '../layout/pagination_types.dart';
import '../layout/reader_paginator.dart';

/// 页面可访问性文本。
///
/// CanvasKit 渲染的正文不在 DOM 中，读屏软件无法直接读取。
/// 这里为每一页生成语义文本，由 `ReaderPager` 挂到 `Semantics` 节点上，
/// 使 TalkBack/VoiceOver/浏览器读屏至少能按页播报正文。
///
/// **已知未覆盖**：浏览器 Ctrl+F 查找与 DOM 文本选择仍需 DOM 镜像层，
/// 见 `docs/12-implementation-status.md` 的未完成项；不得宣称已完成。
String pageSemanticsText(PaginatedChapter paginated, PageSlice page) {
  if (page.isImagePage) {
    final block = paginated.imageBlockOf(page);
    return block?.alt.isNotEmpty == true ? '插图：${block!.alt}' : '插图';
  }
  final buffer = StringBuffer();
  if (paginated.titleBlockIndex != null &&
      page.topBlockIndex == paginated.titleBlockIndex &&
      paginated.titleText != null) {
    buffer.writeln(paginated.titleText);
  }
  for (final line in page.lines) {
    final contentIndex = paginated.contentBlockIndexOf(line.blockIndex);
    if (contentIndex == null) continue;
    final text = paginated.chapter.blocks[contentIndex].text;
    if (text.isEmpty) continue;
    final start = line.charStart.clamp(0, text.length);
    final end = line.charEnd.clamp(start, text.length);
    buffer.write(text.substring(start, end));
    // 段末补句读，避免语义播报连成一片。
    final isBlockEnd = line.lineIndexInBlock ==
        paginated.blocks[line.blockIndex].lines.last.lineIndexInBlock;
    if (isBlockEnd) buffer.write('\n');
  }
  return buffer.toString().trim();
}
