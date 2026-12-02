/// 阅读设置与应用设置（纯 Dart）。
///
/// 键名沿用既有数据契约，便于与历史数据对拍。
library;


/// 阅读排版常量（领域层单一源；reader/layout 的 ReaderTypography 引用本类）。
class ReaderTypographyDefaults {
  const ReaderTypographyDefaults._();

  static const int defaultFontSizeDp = 24;
  static const int defaultLineSpacingMode = 1;
  static const int defaultPageMarginMode = 1;

  static const List<int> fontSizeStepsDp = [
    13, 15, 17, 18, 19, 20, 21, 22, 23, 24,
    25, 26, 27, 28, 29, 32, 36, 40, 44,
  ];
}

/// 翻页模式：1 仿真 / 2 覆盖 / 3 平移 / 4 上下 / 5 无动画。
enum PageTurnMode {
  curl(1, '仿真'),
  cover(2, '覆盖'),
  slide(3, '平移'),
  vertical(4, '上下'),
  none(5, '无动画');

  const PageTurnMode(this.value, this.label);
  final int value;
  final String label;

  static PageTurnMode fromValue(int value) => PageTurnMode.values.firstWhere(
        (m) => m.value == value,
        orElse: () => PageTurnMode.cover,
      );
}

/// 进度显示类型：章内页 + 百分比 / 全书页序。
enum ProgressDisplayType {
  chapterPage(0, '章内页'),
  bookPage(1, '全书页序');

  const ProgressDisplayType(this.value, this.label);
  final int value;
  final String label;
}

/// 阅读设置。
class ReaderSettings {
  const ReaderSettings({
    this.fontSizeDp = ReaderTypographyDefaults.defaultFontSizeDp,
    this.fontName = defaultFontFamily,
    this.lineSpacingMode = ReaderTypographyDefaults.defaultLineSpacingMode,
    this.pageMarginMode = ReaderTypographyDefaults.defaultPageMarginMode,
    this.localLineSpace = 0,
    this.localParagraphSpace = 0,
    this.themeId = defaultThemeId,
    this.dayThemeId = defaultThemeId,
    this.darkThemeId = defaultDarkThemeId,
    this.intelligentTheme = true,
    this.pageTurnMode = 2,
    this.volumeKeyPageTurn = false,
    this.oneHandTurnPage = false,
    this.keepScreenOn = false,
    this.progressDisplayType = 0,
    this.justify = false,
    this.tapZoneMode = 0,
    this.autoReadSeconds = 0,
  });

  /// 打包字体家族（三端同一份子集）。
  static const String defaultFontFamily = 'NotoSansSC';

  static const int defaultThemeId = 2;
  static const int defaultDarkThemeId = 5;

  final int fontSizeDp;
  final String fontName;
  final int lineSpacingMode;
  final int pageMarginMode;
  final double localLineSpace;
  final double localParagraphSpace;
  final int themeId;
  final int dayThemeId;
  final int darkThemeId;
  final bool intelligentTheme;

  /// 1..5，见 [PageTurnMode]。
  final int pageTurnMode;
  final bool volumeKeyPageTurn;
  final bool oneHandTurnPage;
  final bool keepScreenOn;

  /// 0 章内页+百分比 / 1 全书页序。
  final int progressDisplayType;
  final bool justify;

  /// 0 单击=菜单 / 1 左中右分区（28/44/28）。
  final int tapZoneMode;

  /// 自动阅读间隔秒数；0 表示关闭。
  final int autoReadSeconds;

  PageTurnMode get turnMode => PageTurnMode.fromValue(pageTurnMode);

  bool get isNightTheme => themeId >= 5 && themeId <= 7;

  ReaderSettings copyWith({
    int? fontSizeDp,
    String? fontName,
    int? lineSpacingMode,
    int? pageMarginMode,
    double? localLineSpace,
    double? localParagraphSpace,
    int? themeId,
    int? dayThemeId,
    int? darkThemeId,
    bool? intelligentTheme,
    int? pageTurnMode,
    bool? volumeKeyPageTurn,
    bool? oneHandTurnPage,
    bool? keepScreenOn,
    int? progressDisplayType,
    bool? justify,
    int? tapZoneMode,
    int? autoReadSeconds,
  }) =>
      ReaderSettings(
        fontSizeDp: fontSizeDp ?? this.fontSizeDp,
        fontName: fontName ?? this.fontName,
        lineSpacingMode: lineSpacingMode ?? this.lineSpacingMode,
        pageMarginMode: pageMarginMode ?? this.pageMarginMode,
        localLineSpace: localLineSpace ?? this.localLineSpace,
        localParagraphSpace:
            localParagraphSpace ?? this.localParagraphSpace,
        themeId: themeId ?? this.themeId,
        dayThemeId: dayThemeId ?? this.dayThemeId,
        darkThemeId: darkThemeId ?? this.darkThemeId,
        intelligentTheme: intelligentTheme ?? this.intelligentTheme,
        pageTurnMode: pageTurnMode ?? this.pageTurnMode,
        volumeKeyPageTurn: volumeKeyPageTurn ?? this.volumeKeyPageTurn,
        oneHandTurnPage: oneHandTurnPage ?? this.oneHandTurnPage,
        keepScreenOn: keepScreenOn ?? this.keepScreenOn,
        progressDisplayType:
            progressDisplayType ?? this.progressDisplayType,
        justify: justify ?? this.justify,
        tapZoneMode: tapZoneMode ?? this.tapZoneMode,
        autoReadSeconds: autoReadSeconds ?? this.autoReadSeconds,
      );

  Map<String, dynamic> toJson() => {
        'font_size_dp': fontSizeDp,
        'font_name': fontName,
        'line_spacing_mode': lineSpacingMode,
        'page_margin_mode': pageMarginMode,
        'local_line_space': localLineSpace,
        'local_para_space': localParagraphSpace,
        'theme_id': themeId,
        'day_theme_id': dayThemeId,
        'dark_theme_id': darkThemeId,
        'intelligent_theme': intelligentTheme,
        'page_turn_mode': pageTurnMode,
        'volume_key_page_turn': volumeKeyPageTurn,
        'one_hand_turn_page': oneHandTurnPage,
        'keep_screen_on': keepScreenOn,
        'progress_display_type': progressDisplayType,
        'justify': justify,
        'tap_zone_mode': tapZoneMode,
        'auto_read_seconds': autoReadSeconds,
      };

  factory ReaderSettings.fromJson(Map<String, dynamic> json) {
    final fontSize =
        (json['font_size_dp'] as num?)?.toInt() ?? ReaderTypographyDefaults.defaultFontSizeDp;
    final lineSpacing =
        (json['line_spacing_mode'] as num?)?.toInt() ?? ReaderTypographyDefaults.defaultLineSpacingMode;
    final margin =
        (json['page_margin_mode'] as num?)?.toInt() ?? ReaderTypographyDefaults.defaultPageMarginMode;
    final theme = (json['theme_id'] as num?)?.toInt() ?? defaultThemeId;
    final turn = (json['page_turn_mode'] as num?)?.toInt() ?? 2;
    return ReaderSettings(
      fontSizeDp: ReaderTypographyDefaults.fontSizeStepsDp.contains(fontSize)
          ? fontSize
          : ReaderTypographyDefaults.defaultFontSizeDp,
      fontName: json['font_name'] as String? ?? defaultFontFamily,
      lineSpacingMode: lineSpacing >= -1 && lineSpacing <= 2 ? lineSpacing : 1,
      pageMarginMode: margin >= 0 && margin <= 4 ? margin : 1,
      localLineSpace: (json['local_line_space'] as num?)?.toDouble() ?? 0,
      localParagraphSpace:
          (json['local_para_space'] as num?)?.toDouble() ?? 0,
      themeId: theme >= 1 && theme <= 7 ? theme : defaultThemeId,
      dayThemeId: (json['day_theme_id'] as num?)?.toInt() ?? defaultThemeId,
      darkThemeId:
          (json['dark_theme_id'] as num?)?.toInt() ?? defaultDarkThemeId,
      intelligentTheme: json['intelligent_theme'] as bool? ?? true,
      pageTurnMode: turn >= 1 && turn <= 5 ? turn : 2,
      volumeKeyPageTurn: json['volume_key_page_turn'] as bool? ?? false,
      oneHandTurnPage: json['one_hand_turn_page'] as bool? ?? false,
      keepScreenOn: json['keep_screen_on'] as bool? ?? false,
      progressDisplayType:
          (json['progress_display_type'] as num?)?.toInt() ?? 0,
      justify: json['justify'] as bool? ?? false,
      tapZoneMode: (json['tap_zone_mode'] as num?)?.toInt() ?? 0,
      autoReadSeconds: (json['auto_read_seconds'] as num?)?.toInt() ?? 0,
    );
  }
}

/// 应用级设置。
class AppSettings {
  const AppSettings({
    this.skinMode = 'light',
    this.fontScaleLevel = 1,
    this.bootGateDone = false,
    this.dataSource = 'mock',
    this.mockScenario = 'normal',
    this.apiBaseUrl = '',
    this.authToken = '',
    this.deviceId = '',
    this.nickname = '本地读者',
  });

  final String skinMode;
  final int fontScaleLevel;
  final bool bootGateDone;

  /// `mock` / `remote`。
  final String dataSource;
  final String mockScenario;
  final String apiBaseUrl;

  /// 后端登录令牌（空串表示未登录）。
  final String authToken;
  final String deviceId;
  final String nickname;

  bool get isLoggedIn => authToken.isNotEmpty;

  AppSettings copyWith({
    String? skinMode,
    int? fontScaleLevel,
    bool? bootGateDone,
    String? dataSource,
    String? mockScenario,
    String? apiBaseUrl,
    String? authToken,
    String? deviceId,
    String? nickname,
  }) =>
      AppSettings(
        skinMode: skinMode ?? this.skinMode,
        fontScaleLevel: fontScaleLevel ?? this.fontScaleLevel,
        bootGateDone: bootGateDone ?? this.bootGateDone,
        dataSource: dataSource ?? this.dataSource,
        mockScenario: mockScenario ?? this.mockScenario,
        apiBaseUrl: apiBaseUrl ?? this.apiBaseUrl,
        authToken: authToken ?? this.authToken,
        deviceId: deviceId ?? this.deviceId,
        nickname: nickname ?? this.nickname,
      );

  Map<String, dynamic> toJson() => {
        'skin_mode': skinMode,
        'font_scale_level': fontScaleLevel,
        'boot_gate_done': bootGateDone,
        'data_source': dataSource,
        'mock_scenario': mockScenario,
        'api_base_url': apiBaseUrl,
        'auth_token': authToken,
        'device_id': deviceId,
        'nickname': nickname,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        skinMode: json['skin_mode'] as String? ?? 'light',
        fontScaleLevel: (json['font_scale_level'] as num?)?.toInt() ?? 1,
        bootGateDone: json['boot_gate_done'] as bool? ?? false,
        dataSource: json['data_source'] as String? ?? 'mock',
        mockScenario: json['mock_scenario'] as String? ?? 'normal',
        apiBaseUrl: json['api_base_url'] as String? ?? '',
        authToken: json['auth_token'] as String? ?? '',
        deviceId: json['device_id'] as String? ?? '',
        nickname: json['nickname'] as String? ?? '本地读者',
      );
}
