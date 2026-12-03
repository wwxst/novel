import 'package:material_ui/material_ui.dart';

import '../../design/tokens.dart';
import '../layout/pagination_types.dart';
import '../layout/reader_layout_spec.dart';
import '../layout/reader_paginator.dart';

/// 单页绘制器。
///
/// 行位置完全由 [PageSlice.lineTops] 决定，不使用 TextPainter 的行盒堆叠，
/// 从而避免 SkParagraph 行盒取整导致的累计漂移。
class ReaderPagePainter extends CustomPainter {
  ReaderPagePainter({
    required this.paginated,
    required this.page,
    required this.palette,
    required this.highlights,
    this.showTitle = true,
  });

  final PaginatedChapter paginated;
  final PageSlice page;
  final ReaderThemePalette palette;

  /// 划线：blockIndex -> 区间列表。
  final Map<int, List<({int start, int end})>> highlights;

  final bool showTitle;

  ReaderLayoutSpec get spec => paginated.spec;

  @override
  void paint(Canvas canvas, Size size) {
    // 排版规格全部以物理像素（px）表示，而 Canvas 坐标是逻辑像素（dp）。
    // 这里不依赖外部传入的 size：直接按内容盒尺寸绘制并裁剪，
    // 保证「分页内容盒」与「实际绘制区域」始终一致。
    final contentSizeDp = Size(
      spec.viewportWidthPx / spec.density,
      spec.contentHeightPx / spec.density,
    );
    canvas.save();
    canvas.clipRect(Offset.zero & contentSizeDp);
    final scale = 1 / spec.density;
    canvas.scale(scale);
    _paintScaled(canvas, contentSizeDp / scale);
    canvas.restore();
  }

  void _paintScaled(Canvas canvas, Size size) {
    final marginLeft = spec.marginPx.toDouble();
    final contentTop = 0.0;



    if (page.isImagePage) {
      _paintImagePlaceholder(canvas, size, contentTop);
      return;
    }

    // 标题块本身没有行；只要本页页顶锚点落在标题块上，就绘制章标题。
    if (showTitle &&
        paginated.titleBlockIndex != null &&
        page.topBlockIndex == paginated.titleBlockIndex) {
      _paintTitle(canvas, marginLeft, contentTop);
    }

    final lastLineIndexByBlock = _lastLineIndexByBlock();
    for (var i = 0; i < page.lines.length; i++) {
      final line = page.lines[i];
      final block = paginated.blocks[line.blockIndex];
      final text = paginated.chapter.blocks[
              paginated.contentBlockIndexOf(line.blockIndex) ?? -1]
          .text;
      if (text.isEmpty) continue;
      final top = contentTop + page.topOf(i);
      final isFirstLineOfBlock = line.lineIndexInBlock == 0;
      final indent = (block.kind == BlockKindRef.paragraph && isFirstLineOfBlock)
          ? spec.firstLineIndentPx.toDouble()
          : 0.0;
      final isParagraphEnd =
          lastLineIndexByBlock[line.blockIndex] == line.lineIndexInBlock;
      _paintLine(
        canvas: canvas,
        text: text.substring(line.charStart, line.charEnd),
        top: top,
        left: marginLeft + indent,
        maxWidth: spec.contentWidthPx - indent,
        justify: spec.justify && !isParagraphEnd && line.charCount > 1,
        blockIndex: line.blockIndex,
        charStart: line.charStart,
        charEnd: line.charEnd,
      );
    }
  }

  Map<int, int> _lastLineIndexByBlock() {
    final map = <int, int>{};
    for (final block in paginated.blocks) {
      if (block.lines.isNotEmpty) {
        map[block.blockIndex] = block.lines.last.lineIndexInBlock;
      }
    }
    return map;
  }

  void _paintTitle(Canvas canvas, double left, double top) {
    final title = paginated.titleText;
    if (title == null || title.isEmpty) return;
    final painter = TextPainter(
      text: TextSpan(
        text: title,
        style: TextStyle(
          color: palette.text,
          fontSize: spec.titleFontSizePx.toDouble(),
          fontWeight: FontWeight.w600,
          fontFamily: spec.fontFamilyKey.isEmpty ? null : spec.fontFamilyKey,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: spec.contentWidthPx.toDouble());
    painter.paint(canvas, Offset(left, top + spec.titleMarginTopPx));
    painter.dispose();
  }

  void _paintImagePlaceholder(Canvas canvas, Size size, double top) {
    final block = paginated.imageBlockOf(page);
    final rect = Rect.fromLTWH(
      spec.marginPx.toDouble(),
      top + 24,
      spec.contentWidthPx.toDouble(),
      spec.contentHeightPx - 48.0,
    );
    final paint = Paint()
      ..color = palette.controlBackground.withValues(alpha: 0.45)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(AppTokens.radiusCard)),
      paint,
    );
    final textPainter = TextPainter(
      text: TextSpan(
        text: block?.alt.isNotEmpty == true ? block!.alt : '插图',
        style: TextStyle(color: palette.textSecondary, fontSize: 14),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(maxWidth: rect.width - 32);
    textPainter.paint(
      canvas,
      Offset(
        rect.left + (rect.width - textPainter.width) / 2,
        rect.top + (rect.height - textPainter.height) / 2,
      ),
    );
    textPainter.dispose();
  }

  void _paintLine({
    required Canvas canvas,
    required String text,
    required double top,
    required double left,
    required double maxWidth,
    required bool justify,
    required int blockIndex,
    required int charStart,
    required int charEnd,
  }) {
    final baseStyle = TextStyle(
      color: palette.text,
      fontSize: spec.fontSizePx.toDouble(),
      fontFamily: spec.fontFamilyKey.isEmpty ? null : spec.fontFamilyKey,
      height: 1.0,
    );

    TextPainter measure(String value, {double letterSpacing = 0}) {
      final painter = TextPainter(
        text: TextSpan(
          text: value,
          style: baseStyle.copyWith(letterSpacing: letterSpacing),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      return painter;
    }

    var painter = measure(text);
    if (justify) {
      final natural = painter.width;
      final extra = maxWidth - natural;
      if (extra > 0.5 && text.length > 1) {
        painter.dispose();
        painter = measure(
          text,
          letterSpacing: extra / (text.length - 1),
        );
      }
    }

    // 行盒在 pitch 内垂直居中，保持基线稳定。
    final verticalOffset = (spec.linePitchPx - painter.height) / 2;
    final drawTop = top + (verticalOffset > 0 ? verticalOffset : 0);

    _paintHighlights(
      canvas: canvas,
      blockIndex: blockIndex,
      charStart: charStart,
      charEnd: charEnd,
      painter: painter,
      left: left,
      top: drawTop,
    );

    painter.paint(canvas, Offset(left, drawTop));
    painter.dispose();
  }

  /// 按字符区间绘制划线。
  ///
  /// 用 [TextPainter.getBoxesForSelection] 取真实字形盒，而不是按字数比例换算：
  /// 中英混排、标点与两端对齐加字距时，等比例会明显偏移。
  void _paintHighlights({
    required Canvas canvas,
    required int blockIndex,
    required int charStart,
    required int charEnd,
    required TextPainter painter,
    required double left,
    required double top,
  }) {
    final ranges = highlights[blockIndex];
    if (ranges == null || ranges.isEmpty) return;
    final lineLength = charEnd - charStart;
    final paint = Paint()..color = palette.highlight.withValues(alpha: 0.25);
    for (final range in ranges) {
      if (range.end <= charStart || range.start >= charEnd) continue;
      final localStart = (range.start - charStart).clamp(0, lineLength);
      final localEnd = (range.end - charStart).clamp(0, lineLength);
      if (localEnd <= localStart) continue;
      final boxes = painter.getBoxesForSelection(
        TextSelection(baseOffset: localStart, extentOffset: localEnd),
      );
      if (boxes.isEmpty) {
        // 理论上不会发生；保底按比例绘制，避免划线整段消失。
        final startRatio = localStart / lineLength;
        final endRatio = localEnd / lineLength;
        canvas.drawRect(
          Rect.fromLTWH(
            left + painter.width * startRatio,
            top - 2,
            painter.width * (endRatio - startRatio),
            spec.fontSizePx + 4,
          ),
          paint,
        );
        continue;
      }
      for (final box in boxes) {
        canvas.drawRect(
          Rect.fromLTRB(
            left + box.left,
            top - 2,
            left + box.right,
            top + spec.fontSizePx + 4,
          ),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant ReaderPagePainter oldDelegate) =>
      oldDelegate.page != page ||
      oldDelegate.palette != palette ||
      oldDelegate.highlights != highlights ||
      oldDelegate.paginated.fingerprint != paginated.fingerprint;
}
