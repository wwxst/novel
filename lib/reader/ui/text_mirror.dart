import 'package:material_ui/material_ui.dart';

import '../../domain/models/chapter.dart';
import '../layout/pagination_types.dart';
import '../layout/reader_paginator.dart';

/// 阅读器文本镜像（Web 专用，其余平台返回 null）。
///
/// CanvasKit 把正文画进 canvas，DOM 里没有文字，导致：
/// - 浏览器 Ctrl+F 搜不到正文；
/// - 无法用系统选择/复制；
/// - 读屏软件读不到。
///
/// 方案：在 canvas 上叠一层**整章**文本，视觉透明但可被查找/选择/读屏。
/// 用 Flutter 的 `Text` + `Opacity(0)` 不行（Flutter 自己绘制），
/// 因此 Web 端使用平台视图（`HtmlElementView`）渲染真实 DOM。
///
/// 本文件是条件导入的「非 Web」实现；Web 实现见 `text_mirror_web.dart`。
Widget? buildChapterTextMirror({
  required PaginatedChapter paginated,
  required Color textColor,
  required double fontSize,
  required double opacity,
}) {
  return null;
}

/// 整章纯文本（镜像与调试共用）。
String chapterMirrorText(PaginatedChapter paginated) {
  final buffer = StringBuffer();
  final title = paginated.titleText;
  if (title != null && title.isNotEmpty) {
    buffer.writeln(title);
    buffer.writeln();
  }
  for (final block in paginated.chapter.blocks) {
    switch (block.kind) {
      case BlockKind.paragraph:
      case BlockKind.quote:
        if (block.text.isNotEmpty) {
          buffer.writeln(block.text);
          buffer.writeln();
        }
      case BlockKind.title:
        if (block.text.isNotEmpty) {
          buffer.writeln(block.text);
          buffer.writeln();
        }
      case BlockKind.image:
        if (block.alt.isNotEmpty) {
          buffer.writeln('［插图：${block.alt}］');
          buffer.writeln();
        }
    }
  }
  return buffer.toString().trimRight();
}

/// 每页文本（用于逐页定位）。
String pageMirrorText(PaginatedChapter paginated, PageSlice page) {
  if (page.isImagePage) {
    final block = paginated.imageBlockOf(page);
    return block?.alt.isNotEmpty == true ? '［插图：${block!.alt}］' : '［插图］';
  }
  final buffer = StringBuffer();
  for (final line in page.lines) {
    final index = paginated.contentBlockIndexOf(line.blockIndex);
    if (index == null) continue;
    final text = paginated.chapter.blocks[index].text;
    final start = line.charStart.clamp(0, text.length);
    final end = line.charEnd.clamp(start, text.length);
    buffer.write(text.substring(start, end));
    final isBlockEnd = paginated.blocks[line.blockIndex].lines.last.lineIndexInBlock ==
        line.lineIndexInBlock;
    if (isBlockEnd) buffer.write('\n');
  }
  return buffer.toString().trimRight();
}
