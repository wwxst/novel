import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';

/// 应用主题。
class AppTheme {
  const AppTheme._();

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppTokens.bgPage,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppTokens.brandOrange,
        brightness: Brightness.light,
        surface: AppTokens.bgPage,
      ),
    );
    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: AppTokens.bgPage,
        foregroundColor: AppTokens.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppTokens.textPrimary,
          fontSize: AppTokens.fontSize18,
          fontWeight: FontWeight.w600,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppTokens.divider,
        thickness: 0.5,
        space: 0.5,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppTokens.bgCard,
        selectedItemColor: AppTokens.brandOrange,
        unselectedItemColor: AppTokens.textSecondary,
        type: BottomNavigationBarType.fixed,
        showUnselectedLabels: true,
        selectedLabelStyle: TextStyle(fontSize: AppTokens.fontSize10),
        unselectedLabelStyle: TextStyle(fontSize: AppTokens.fontSize10),
      ),
      textTheme: base.textTheme.apply(
        bodyColor: AppTokens.textPrimary,
        displayColor: AppTokens.textPrimary,
      ),
      splashFactory: InkSparkle.splashFactory,
    );
  }

  static ThemeData dark() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppTokens.readerBgBlack2,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppTokens.brandOrange,
        brightness: Brightness.dark,
        surface: AppTokens.readerBgBlack2,
      ),
    );
    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: AppTokens.readerBgBlack2,
        foregroundColor: AppTokens.darkText,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppTokens.readerBgBlack2,
        selectedItemColor: AppTokens.brandOrange,
        unselectedItemColor: AppTokens.darkTextSecondary,
        type: BottomNavigationBarType.fixed,
        showUnselectedLabels: true,
        selectedLabelStyle: TextStyle(fontSize: AppTokens.fontSize10),
        unselectedLabelStyle: TextStyle(fontSize: AppTokens.fontSize10),
      ),
    );
  }
}
