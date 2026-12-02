import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../bootstrap/providers.dart';
import 'app_theme.dart';
import 'router.dart';

/// 应用根：主题 + 路由。
class NovelApp extends ConsumerStatefulWidget {
  const NovelApp({super.key});

  @override
  ConsumerState<NovelApp> createState() => _NovelAppState();
}

class _NovelAppState extends ConsumerState<NovelApp> {
  late final GoRouter _router = buildRouter();

  @override
  Widget build(BuildContext context) {
    final appSettings = ref.watch(appSettingsProvider);
    final isDark = appSettings.skinMode == 'dark';
    return MaterialApp.router(
      title: '小说阅读',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      routerConfig: _router,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        final level = appSettings.fontScaleLevel.clamp(0, 4);
        final scale = const [0.85, 1.0, 1.15, 1.3, 1.5][level];
        return MediaQuery(
          data: media.copyWith(
            textScaler: TextScaler.linear(scale),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
