import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'bootstrap/app_graph.dart';
import 'bootstrap/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Web 使用 path URL，便于深链与刷新；部署侧需 SPA rewrite。
  usePathUrlStrategy();
  final graph = await AppGraph.create();
  runApp(
    ProviderScope(
      overrides: [appGraphProvider.overrideWithValue(graph)],
      child: const NovelApp(),
    ),
  );
}
