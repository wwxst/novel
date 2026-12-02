import 'package:material_ui/material_ui.dart';

/// 设计 token（自研设计基线的单一数值源）。
///
/// 数值来自视觉测量规格：颜色、间距、圆角、字号。UI 代码不得写裸色值/裸 dp，
/// 由 `tool/arch_check.dart` 检查。
class AppTokens {
  const AppTokens._();

  // 颜色
  static const Color bgPage = Color(0xFFF6F6F6);
  static const Color bgCard = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF000000);
  static const Color textSecondary = Color(0xFF999999);
  static const Color textTertiary = Color(0xFFB3B3B3);
  static const Color brandOrange = Color(0xFFFA6725);
  static const Color brandOrange10 = Color(0x1AFA6725);
  static const Color brandGold = Color(0xFFD7A461);
  static const Color goldNumber1 = Color(0xFFDCAD6D);
  static const Color badgeHot = Color(0xFFF64623);
  static const Color searchPillBg = Color(0xFFF7F7F7);
  static const Color searchAiBanner = Color(0xFFF3F1FE);
  static const Color bannerLogin = Color(0xFFF3F4EC);
  static const Color rankTop = Color(0xFFFAF5F2);
  static const Color rankTitleInk = Color(0xFF592D00);
  static const Color rankSidebarBg = Color(0xFFFAFAFA);
  static const Color divider = Color(0x0F000000);
  static const Color overlayScrim = Color(0x59000000);

  // 阅读器纸色（7 档）
  static const Color readerBgWhite = Color(0xFFF6F6F6);
  static const Color readerBgYellow = Color(0xFFE8E3CE);
  static const Color readerBgGreen = Color(0xFFE4F0D8);
  static const Color readerBgBlue = Color(0xFFD8E4F0);
  static const Color readerBgBlack1 = Color(0xFF0E0E0E);
  static const Color readerBgBlack2 = Color(0xFF1A1A1A);
  static const Color readerBgBlack3 = Color(0xFF262626);

  static const Color readerTextWhite = Color(0xFF000000);
  static const Color readerTextYellow = Color(0xFF141000);
  static const Color readerTextGreen = Color(0xFF000000);
  static const Color readerTextBlue = Color(0xFF000000);
  static const Color readerTextBlack1 = Color(0xFFB7B7B7);
  static const Color readerTextBlack2 = Color(0xFF808080);
  static const Color readerTextBlack3 = Color(0xFF8C8C8C);
  static const Color readerTextSecondaryYellow = Color(0xFF938E7C);

  static const Color readerHighlightWhite = Color(0xFFFA6725);
  static const Color readerHighlightYellow = Color(0xFFCC8114);
  static const Color readerHighlightGreen = Color(0xFF65992E);
  static const Color readerHighlightBlue = Color(0xFF3D85CC);
  static const Color readerHighlightBlack = Color(0x99FA6725);

  // 暗色外壳
  static const Color darkBg = Color(0xFF1A1A1A);
  static const Color darkText = Color(0xFFE8E8E8);
  static const Color darkTextSecondary = Color(0xFF808080);

  // 榜单名次
  static const Color rankSilver = Color(0xFFB8B8B8);
  static const Color rankBronze = Color(0xFFC49A6C);

  static const Color readerTrack = Color(0xFFDAD6C1);
  static const Color readerPillBg = Color(0xFFDAD6C1);
  static const Color readerCardYellow = Color(0xFFFAF2DE);

  // 间距
  static const double space4 = 4;
  static const double space8 = 8;
  static const double space12 = 12;
  static const double space16 = 16;
  static const double space20 = 20;
  static const double space24 = 24;

  static const double pageH = 12;
  static const double pageH2 = 16;

  // 圆角
  static const double radiusCard = 8;
  static const double radiusCover = 6;
  static const double radiusPill = 22;
  static const double radiusSheet = 16;
  static const double radiusBadge = 2;
  static const double radiusReaderControl = 16;
  static const double radiusReaderSwatch = 100;

  // 尺寸
  static const double bottomTabHeight = 44;
  static const double toolBarHeight = 44;
  static const double readerFooterHeight = 37;
  static const double readerMenuProgressHeight = 58;
  static const double searchRowHeight = 48;
  static const double channelTabRowHeight = 38;
  static const double rankRowHeight = 66;
  static const double rankCategoryRowHeight = 49;
  static const double catalogItemHeight = 75;
  static const double badgeHeight = 14;
  static const double rankSidebarWidth = 80;
  static const double searchBookCover = 68;
  static const double readerThemeSwatch = 32;

  // 字号
  static const double fontSize10 = 10;
  static const double fontSize11 = 11;
  static const double fontSize12 = 12;
  static const double fontSize14 = 14;
  static const double fontSize15 = 15;
  static const double fontSize16 = 16;
  static const double fontSize18 = 18;
  static const double fontSize20 = 20;
  static const double fontSize24 = 24;
  static const double fontSize32 = 32;

  // 全局字号缩放 5 档
  static const List<double> fontScaleLevels = [0.85, 1.0, 1.15, 1.3, 1.5];
}

/// 阅读器 7 档主题色板。
class ReaderThemePalette {
  const ReaderThemePalette({
    required this.id,
    required this.name,
    required this.background,
    required this.text,
    required this.textSecondary,
    required this.highlight,
    required this.menuBackground,
    required this.controlBackground,
    required this.cardBackground,
  });

  final int id;
  final String name;
  final Color background;
  final Color text;
  final Color textSecondary;
  final Color highlight;
  final Color menuBackground;
  final Color controlBackground;
  final Color cardBackground;

  bool get isNight => id >= 5 && id <= 7;
}

class ReaderThemes {
  const ReaderThemes._();

  static const int defaultThemeId = 2;
  static const int defaultDarkThemeId = 5;

  static const Color _controlPlaceholder = AppTokens.readerTrack;

  static const List<ReaderThemePalette> palettes = [
    ReaderThemePalette(
      id: 1,
      name: '白',
      background: AppTokens.readerBgWhite,
      text: AppTokens.readerTextWhite,
      textSecondary: Color(0x66000000),
      highlight: AppTokens.readerHighlightWhite,
      menuBackground: AppTokens.readerBgWhite,
      controlBackground: _controlPlaceholder,
      cardBackground: AppTokens.readerCardYellow,
    ),
    ReaderThemePalette(
      id: 2,
      name: '米黄',
      background: AppTokens.readerBgYellow,
      text: AppTokens.readerTextYellow,
      textSecondary: Color(0x66141000),
      highlight: AppTokens.readerHighlightYellow,
      menuBackground: AppTokens.readerBgYellow,
      controlBackground: AppTokens.readerPillBg,
      cardBackground: AppTokens.readerCardYellow,
    ),
    ReaderThemePalette(
      id: 3,
      name: '豆绿',
      background: AppTokens.readerBgGreen,
      text: AppTokens.readerTextGreen,
      textSecondary: Color(0x66000000),
      highlight: AppTokens.readerHighlightGreen,
      menuBackground: AppTokens.readerBgGreen,
      controlBackground: _controlPlaceholder,
      cardBackground: AppTokens.readerCardYellow,
    ),
    ReaderThemePalette(
      id: 4,
      name: '淡蓝',
      background: AppTokens.readerBgBlue,
      text: AppTokens.readerTextBlue,
      textSecondary: Color(0x66000000),
      highlight: AppTokens.readerHighlightBlue,
      menuBackground: AppTokens.readerBgBlue,
      controlBackground: _controlPlaceholder,
      cardBackground: AppTokens.readerCardYellow,
    ),
    ReaderThemePalette(
      id: 5,
      name: '夜间1',
      background: AppTokens.readerBgBlack1,
      text: AppTokens.readerTextBlack1,
      textSecondary: Color(0x99B7B7B7),
      highlight: AppTokens.readerHighlightBlack,
      menuBackground: AppTokens.readerBgBlack1,
      controlBackground: _controlPlaceholder,
      cardBackground: AppTokens.readerCardYellow,
    ),
    ReaderThemePalette(
      id: 6,
      name: '夜间2',
      background: AppTokens.readerBgBlack2,
      text: AppTokens.readerTextBlack2,
      textSecondary: Color(0x99808080),
      highlight: AppTokens.readerHighlightBlack,
      menuBackground: AppTokens.readerBgBlack2,
      controlBackground: _controlPlaceholder,
      cardBackground: AppTokens.readerCardYellow,
    ),
    ReaderThemePalette(
      id: 7,
      name: '夜间3',
      background: AppTokens.readerBgBlack3,
      text: AppTokens.readerTextBlack3,
      textSecondary: Color(0x998C8C8C),
      highlight: AppTokens.readerHighlightBlack,
      menuBackground: AppTokens.readerBgBlack3,
      controlBackground: _controlPlaceholder,
      cardBackground: AppTokens.readerCardYellow,
    ),
  ];

  static ReaderThemePalette palette(int themeId) =>
      palettes.firstWhere((p) => p.id == themeId, orElse: () => palettes[1]);

  static bool isNight(int themeId) => themeId >= 5 && themeId <= 7;
}
