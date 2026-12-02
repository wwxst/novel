import '../../domain/models/reader_settings.dart';
import 'layout_fingerprint.dart';
import 'pagination_types.dart';

/// 阅读器排版常量表（单一数值源）。
///
/// 数值来自既有设计基线的实测表，与 Android 参考工程 `ReaderTypography.kt` 一致。
/// 参考设备：1080×2400 @420dpi，即 2.625 px/dp。
class ReaderTypography {
  const ReaderTypography._();

  static const double refDensity = 2.625;

  /// 章标题字号系数（实测重标定，见设计基线）。
  static const double titleFontEm = 1.10;

  /// 章标题上间距（px @420dpi）。
  static const double titleMarginTopRefPx = 27;

  /// 章标题与正文首段间距（px @420dpi）。
  static const double titleBodyGapRefPx = 90;

  /// 顶栏高度（dp），正文内容盒顶部。
  static const double topBarHeightDp = 44.2;

  /// 底栏高度（dp），正文内容盒底部。
  static const double bottomBarHeightDp = 37;

  /// 24dp 下四档行 pitch（px，实测）。key 为 lineSpacingMode：-1/0/1/2。
  static const Map<int, int> linePitchPxAt24Dp = {
    -1: 113,
    0: 129,
    1: 138,
    2: 153,
  };

  /// 24dp 下四档段间额外间距（px，实测）。
  static const Map<int, int> paragraphGapPxAt24Dp = {
    -1: 41,
    0: 49,
    1: 50,
    2: 63,
  };

  /// 页边距档 → 墨迹边距（dp）：0=小(20) / 1=适中(24) / 2=较大(28) / 3=大(32) / 4=智能(24)。
  static const Map<int, int> pageMarginDp = {
    0: 20,
    1: 24,
    2: 28,
    3: 32,
    4: 24,
  };

  static const int defaultPageMarginMode =
      ReaderTypographyDefaults.defaultPageMarginMode;
  static const int defaultLineSpacingMode =
      ReaderTypographyDefaults.defaultLineSpacingMode;
  static const int defaultFontSizeDp =
      ReaderTypographyDefaults.defaultFontSizeDp;

  /// 19 档字号（领域层单一源）。
  static const List<int> fontSizeStepsDp =
      ReaderTypographyDefaults.fontSizeStepsDp;

  static int linePitchPx(int fontSizeDp, int lineSpacingMode, double density) =>
      _scaleFrom24(
        linePitchPxAt24Dp[lineSpacingMode] ?? linePitchPxAt24Dp[1]!,
        fontSizeDp,
        density,
      );

  static int paragraphGapPx(
    int fontSizeDp,
    int lineSpacingMode,
    double density,
  ) =>
      _scaleFrom24(
        paragraphGapPxAt24Dp[lineSpacingMode] ?? paragraphGapPxAt24Dp[1]!,
        fontSizeDp,
        density,
      );

  static int marginDp(int pageMarginMode) =>
      pageMarginDp[pageMarginMode] ?? pageMarginDp[defaultPageMarginMode]!;

  static int marginPx(int pageMarginMode, double density) =>
      (marginDp(pageMarginMode) * density).round();

  static int topInsetPx(double density) =>
      (topBarHeightDp * density).round();

  static int bottomInsetPx(double density) =>
      (bottomBarHeightDp * density).round();

  /// 章标题块占位高度（px）。
  static int titleBlockHeightPx(int fontSizeDp, double density) {
    final fontSizePx = (fontSizeDp * density).round();
    return (titleMarginTopRefPx / refDensity * density).round() +
        (titleFontEm * fontSizePx).round() +
        (titleBodyGapRefPx / refDensity * density).round();
  }

  static int _scaleFrom24(int referencePx, int fontSizeDp, double density) =>
      (referencePx * (fontSizeDp / 24.0) * (density / refDensity)).round();
}

/// 一次排版所需的全部几何常量（不可变快照）。
///
/// 主题色不进入本规格：换主题只换颜色，不触发重排。
class ReaderLayoutSpec {
  ReaderLayoutSpec({
    required this.fontSizeDp,
    required this.fontFamilyKey,
    required this.lineSpacingMode,
    required this.pageMarginMode,
    required this.viewportWidthPx,
    required this.viewportHeightPx,
    required this.density,
    required this.topInsetPx,
    required this.bottomInsetPx,
    this.justify = false,
    this.contentVersion = 1,
  }) {
    if (fontSizeDp <= 0) throw ArgumentError('fontSizeDp 必须 > 0');
    if (viewportWidthPx <= 0 || viewportHeightPx <= 0) {
      throw ArgumentError('视口尺寸必须 > 0');
    }
    if (density <= 0) throw ArgumentError('density 必须 > 0');
    if (topInsetPx < 0 || bottomInsetPx < 0) {
      throw ArgumentError('内容盒 inset 不能为负');
    }
  }

  final int fontSizeDp;
  final String fontFamilyKey;
  final int lineSpacingMode;
  final int pageMarginMode;
  final int viewportWidthPx;
  final int viewportHeightPx;
  final double density;
  final int topInsetPx;
  final int bottomInsetPx;
  final bool justify;
  final int contentVersion;

  int get fontSizePx => (fontSizeDp * density).round();

  int get linePitchPx =>
      ReaderTypography.linePitchPx(fontSizeDp, lineSpacingMode, density);

  int get paragraphGapPx =>
      ReaderTypography.paragraphGapPx(fontSizeDp, lineSpacingMode, density);

  int get marginPx => ReaderTypography.marginPx(pageMarginMode, density);

  int get contentWidthPx => viewportWidthPx - 2 * marginPx;

  int get contentHeightPx => viewportHeightPx - topInsetPx - bottomInsetPx;

  int get firstLineIndentPx => 2 * fontSizePx;

  int get titleBlockHeightPx =>
      ReaderTypography.titleBlockHeightPx(fontSizeDp, density);

  int get titleFontSizePx => (ReaderTypography.titleFontEm * fontSizePx).round();

  int get titleMarginTopPx =>
      (ReaderTypography.titleMarginTopRefPx / ReaderTypography.refDensity * density)
          .round();

  int get titleBodyGapPx =>
      (ReaderTypography.titleBodyGapRefPx / ReaderTypography.refDensity * density)
          .round();

  String get layoutFingerprint => LayoutFingerprint.compute(
        fontSizeDp: fontSizeDp,
        fontFamilyKey: fontFamilyKey,
        lineSpacingMode: lineSpacingMode,
        pageMarginMode: pageMarginMode,
        viewportWidthPx: viewportWidthPx,
        viewportHeightPx: viewportHeightPx,
        devicePixelRatio: density,
        titleBlockHeightPx: titleBlockHeightPx,
        justify: justify,
        contentVersion: contentVersion,
      );

  PaginationParams toPaginationParams() => PaginationParams(
        contentWidthPx: contentWidthPx,
        contentHeightPx: contentHeightPx,
        linePitchPx: linePitchPx,
        paragraphGapPx: paragraphGapPx,
        firstLineIndentPx: firstLineIndentPx,
        titleBlockHeightPx: titleBlockHeightPx,
      );

  @override
  String toString() =>
      'ReaderLayoutSpec(${fontSizeDp}dp, pitch=$linePitchPx, '
      'content=$contentWidthPx×$contentHeightPx, fp=${layoutFingerprint.substring(0, 8)})';
}
