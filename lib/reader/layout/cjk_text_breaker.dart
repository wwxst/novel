import 'cjk_chars.dart';
import 'pagination_types.dart';

/// CJK 断行器（纯 Dart）：中文按字、西文按词、命中避头尾禁则时回退。
///
/// 与 Android 参考工程 `CjkTextBreaker.kt` 算法一致，逐条对应：
/// 1. 全角字符宽度由 [CharWidthMeasurer] 给出；
/// 2. 首行可用宽 = contentWidth − firstLineIndent；
/// 3. 贪心累加宽度断行；
/// 4. 避头尾：行首禁则字符 / 行尾禁则字符时把前一个单元挪到下一行；
/// 5. 不做标点挤压。
class CjkTextBreaker {
  CjkTextBreaker(this.measurer);

  final CharWidthMeasurer measurer;

  /// 把一个块（段）断成行。
  ///
  /// [text] 不应含换行（换行请先由章节切分器处理）。
  /// [contentWidthPx] 为内容区宽度（px），[firstLineIndentPx] 为首行缩进。
  List<BreakedLine> breakBlock({
    required String text,
    required int blockIndex,
    required double contentWidthPx,
    double firstLineIndentPx = 0,
    bool Function()? isActive,
  }) {
    if (contentWidthPx <= 0) {
      throw ArgumentError.value(contentWidthPx, 'contentWidthPx', '必须 > 0');
    }
    if (text.isEmpty) return const [];

    final units = _tokenize(text, contentWidthPx, firstLineIndentPx);
    final lines = <BreakedLine>[];
    var lineStartUnit = 0;
    var lineIndexInBlock = 0;

    while (lineStartUnit < units.length) {
      if (isActive != null && !isActive()) throw const PaginationCancelled();
      final isFirstLine = lines.isEmpty;
      final available = isFirstLine
          ? (contentWidthPx - firstLineIndentPx).clamp(1.0, double.infinity)
          : contentWidthPx;

      // 贪心装行
      var end = lineStartUnit;
      var usedWidth = 0.0;
      while (end < units.length) {
        final unitWidth = units[end].widthPx;
        if (end > lineStartUnit && usedWidth + unitWidth > available) break;
        usedWidth += unitWidth;
        end++;
      }

      // 避头尾：把位于行首的禁则字符 / 位于行尾的禁则字符，连同前一个单元挪到下一行
      var cut = end;
      while (cut < units.length) {
        final nextStartsWithForbidden =
            forbidsLineStart(text[units[cut].start]);
        final currentEndsWithForbidden = cut > lineStartUnit + 1 &&
            forbidsLineEnd(text[units[cut - 1].end - 1]);
        if (!nextStartsWithForbidden && !currentEndsWithForbidden) break;
        cut--;
        if (cut <= lineStartUnit) {
          // 整行都是禁则字符（极端输入）：至少保留一个字符，避免死循环
          cut = lineStartUnit + 1;
          break;
        }
      }

      final firstUnit = units[lineStartUnit];
      final lastUnit = units[cut - 1];
      var lineWidth = 0.0;
      for (var i = lineStartUnit; i < cut; i++) {
        lineWidth += units[i].widthPx;
      }
      lines.add(BreakedLine(
        blockIndex: blockIndex,
        charStart: firstUnit.start,
        charEnd: lastUnit.end,
        lineIndexInBlock: lineIndexInBlock,
        widthPx: lineWidth,
      ));
      lineIndexInBlock++;
      lineStartUnit = cut;
    }
    return lines;
  }

  /// 把文本切成不可拆单元：ASCII 词（不超宽时）或单字符。
  List<_Unit> _tokenize(
    String text,
    double contentWidthPx,
    double firstLineIndentPx,
  ) {
    final minAvailable =
        (contentWidthPx - firstLineIndentPx).clamp(1.0, double.infinity);
    final units = <_Unit>[];
    var i = 0;
    while (i < text.length) {
      final codeUnit = text.codeUnitAt(i);
      if (isAsciiWordChar(codeUnit)) {
        var end = i + 1;
        var wordWidth = measurer.widthOfRange(text, i, end);
        while (end < text.length && isAsciiWordChar(text.codeUnitAt(end))) {
          wordWidth = measurer.widthOfRange(text, i, end + 1);
          end++;
        }
        if (wordWidth <= minAvailable) {
          units.add(_Unit(start: i, end: end, widthPx: wordWidth));
        } else {
          // 超长西文词（罕见）：按字符硬拆
          for (var k = i; k < end; k++) {
            units.add(_Unit(
              start: k,
              end: k + 1,
              widthPx: measurer.widthOfRange(text, k, k + 1),
            ));
          }
        }
        i = end;
      } else {
        units.add(_Unit(
          start: i,
          end: i + 1,
          widthPx: measurer.widthOfRange(text, i, i + 1),
        ));
        i++;
      }
    }
    return units;
  }
}

class _Unit {
  const _Unit({required this.start, required this.end, required this.widthPx});
  final int start;
  final int end;
  final double widthPx;
}

/// 纯算法测试用的假测量器：CJK=1em、ASCII=0.5em。
class FakeCharWidthMeasurer implements CharWidthMeasurer {
  const FakeCharWidthMeasurer({this.fullWidth = 63.0, this.halfWidth = 31.5});

  final double fullWidth;
  final double halfWidth;

  @override
  double widthOfRange(String text, int start, int end) {
    var width = 0.0;
    for (var i = start; i < end; i++) {
      width += isFullWidth(text.codeUnitAt(i)) ? fullWidth : halfWidth;
    }
    return width;
  }
}
