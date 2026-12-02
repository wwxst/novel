/// 分页数据类型与纯 Dart 断行/装页算法。
///
/// 这些类型与 Android 参考工程的 `PaginationTypes.kt` / `CjkTextBreaker.kt` /
/// `PageComposer.kt` 一一对应，语义保持一致；不同之处：
/// - 取消改用 `PaginationCancelled` 异常（Dart 没有 `CancellationException` 的等价语义）；
/// - 字符下标统一为 UTF-16 code unit（与 Dart String 一致）。
library;

/// 字宽测量抽象。纯算法测试用 [FakeCharWidthMeasurer]；Flutter 侧用 TextPainter 实现。
abstract class CharWidthMeasurer {
  /// 返回从 [start] 到 [end] 的子串宽度（px）。
  ///
  /// 以子串为单位而非单字符，是因为真实字体存在字距/连字，单字符相加不等于子串宽度。
  /// 纯算法实现可以按字符累加。
  double widthOfRange(String text, int start, int end);
}

/// 分页被取消。
class PaginationCancelled implements Exception {
  const PaginationCancelled();
  @override
  String toString() => 'PaginationCancelled';
}

/// 断行后的一行。
///
/// `charStart`/`charEnd` 为**块内** UTF-16 下标，左闭右开。
class BreakedLine {
  const BreakedLine({
    required this.blockIndex,
    required this.charStart,
    required this.charEnd,
    required this.lineIndexInBlock,
    required this.widthPx,
  });

  final int blockIndex;
  final int charStart;
  final int charEnd;
  final int lineIndexInBlock;
  final double widthPx;

  int get charCount => charEnd - charStart;

  Map<String, dynamic> toJson() => {
        'blockIndex': blockIndex,
        'charStart': charStart,
        'charEnd': charEnd,
        'lineIndexInBlock': lineIndexInBlock,
        'widthPx': widthPx,
      };

  @override
  String toString() =>
      'BreakedLine(b=$blockIndex, [$charStart,$charEnd), line=$lineIndexInBlock, w=$widthPx)';
}

/// 一页的排版结果。
class PageSlice {
  const PageSlice({
    required this.pageIndex,
    required this.topBlockIndex,
    required this.topCharOffsetInBlock,
    required this.lines,
    this.lineTops = const [],
    this.usedHeightPx = 0,
    this.isImagePage = false,
  });

  final int pageIndex;
  final int topBlockIndex;
  final int topCharOffsetInBlock;
  final List<BreakedLine> lines;

  /// 每行在页内的 y 偏移（px）。与 [lines] 一一对应。
  final List<double> lineTops;
  final int usedHeightPx;

  /// 图片独占页（lines 为空，由渲染层绘制图片块）。
  final bool isImagePage;

  bool get isEmpty => lines.isEmpty && !isImagePage;

  double topOf(int lineIndex) =>
      lineIndex >= 0 && lineIndex < lineTops.length ? lineTops[lineIndex] : 0;

  Map<String, dynamic> toJson() => {
        'pageIndex': pageIndex,
        'topBlockIndex': topBlockIndex,
        'topCharOffsetInBlock': topCharOffsetInBlock,
        'usedHeightPx': usedHeightPx,
        'isImagePage': isImagePage,
        'lines': lines.map((l) => l.toJson()).toList(),
      };
}

/// 已完成断行的块（装页输入）。
class ComposedBlock {
  const ComposedBlock({
    required this.blockIndex,
    required this.kind,
    required this.lines,
  });

  final int blockIndex;
  final BlockKindRef kind;
  final List<BreakedLine> lines;
}

/// 与 `chapter.dart` 的 [BlockKind] 对应的轻量枚举，避免纯排版层 import 内容模型。
enum BlockKindRef { title, paragraph, quote, image }

/// 装页参数。数值由调用方按实测表传入。
class PaginationParams {
  PaginationParams({
    required this.contentWidthPx,
    required this.contentHeightPx,
    required this.linePitchPx,
    required this.paragraphGapPx,
    this.firstLineIndentPx = 0,
    this.titleBlockHeightPx = 0,
    this.addParagraphGapAtPageTop = false,
    this.imageBreakAlways = true,
  }) {
    if (contentWidthPx <= 0) throw ArgumentError('contentWidthPx 必须 > 0');
    if (contentHeightPx <= 0) throw ArgumentError('contentHeightPx 必须 > 0');
    if (linePitchPx <= 0) throw ArgumentError('linePitchPx 必须 > 0');
    if (paragraphGapPx < 0) throw ArgumentError('paragraphGapPx 不能为负');
    if (firstLineIndentPx < 0) throw ArgumentError('firstLineIndentPx 不能为负');
    if (titleBlockHeightPx < 0) throw ArgumentError('titleBlockHeightPx 不能为负');
  }

  final int contentWidthPx;
  final int contentHeightPx;
  final int linePitchPx;
  final int paragraphGapPx;
  final int firstLineIndentPx;
  final int titleBlockHeightPx;
  final bool addParagraphGapAtPageTop;
  final bool imageBreakAlways;
}
