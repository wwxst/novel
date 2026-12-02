import 'package:material_ui/material_ui.dart';

import '../layout/pagination_types.dart';

/// 基于 TextPainter 的字宽测量器。
///
/// 只用于断行测量；行位置由排版层按固定 pitch 摆放，不使用 TextPainter 的行盒堆叠。
class TextPainterCharMeasurer implements CharWidthMeasurer {
  TextPainterCharMeasurer(this.textStyle);

  final TextStyle textStyle;
  final Map<String, double> _cache = {};

  @override
  double widthOfRange(String text, int start, int end) {
    if (start >= end) return 0;
    final key = '$start:$end:${text.length}';
    final cached = _cache[key];
    if (cached != null) return cached;
    final painter = TextPainter(
      text: TextSpan(text: text.substring(start, end), style: textStyle),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    if (_cache.length > 4000) _cache.clear();
    _cache[key] = width;
    return width;
  }
}
