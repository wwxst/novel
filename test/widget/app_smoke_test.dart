import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:novel/app/app_theme.dart';
import 'package:novel/bootstrap/app_graph.dart';
import 'package:novel/data/db/app_database.dart';
import 'package:novel/bootstrap/providers.dart';
import 'package:novel/features/book_detail/book_detail_screen.dart';
import 'package:novel/features/home/home_screen.dart';
import 'package:novel/features/mine/mine_screen.dart';
import 'package:novel/features/settings/settings_screen.dart';
import 'package:novel/features/shelf/shelf_screen.dart';

/// Widget 冒烟测试：真实 AppGraph（内存库 + 打包 Mock 资产）。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // 测试环境禁用 sembast 的协作让出（会创建真实 timer，与 fake async 冲突）。
  disableSembastCooperator();

  late AppGraph graph;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    graph = await AppGraph.create(
      database: await AppDatabase.open(
        factory: databaseFactoryMemory,
        path: 'widget-test.db',
      ),
      prefs: await SharedPreferences.getInstance(),
      startAutoFlush: false,
    );
  });

  tearDown(() async {
    await graph.dispose();
  });

  Future<void> pumpApp(WidgetTester tester, Widget screen) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appGraphProvider.overrideWithValue(graph)],
        child: MaterialApp(theme: AppTheme.light(), home: screen),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
  }

  testWidgets('书城首页加载书籍列表', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);

    await pumpApp(tester, const HomeScreen());
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text('推荐'), findsOneWidget);
    expect(find.text('搜索书名 / 作者 / 分类'), findsOneWidget);
    expect(find.byType(ListView), findsOneWidget);
    // 至少渲染一本书
    expect(find.text('山海旧闻'), findsWidgets);
  });

  testWidgets('书架空态', (tester) async {
    await pumpApp(tester, const ShelfScreen());
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('书架还是空的'), findsOneWidget);

    // 收藏子 tab：空态文案与入口。
    await tester.tap(find.text('收藏'));
    await tester.pumpAndSettle();
    expect(find.textContaining('还没有收藏的书籍'), findsOneWidget);
  });

  testWidgets('详情页显示开始阅读按钮', (tester) async {
    await pumpApp(tester, const BookDetailScreen(bookId: '9000000000000000001'));
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text('开始阅读'), findsOneWidget);
    expect(find.text('加入书架'), findsOneWidget);
    expect(find.text('山海旧闻'), findsWidgets);
  });

  testWidgets('我的页显示未登录', (tester) async {
    await pumpApp(tester, const MineScreen());
    await tester.pumpAndSettle();
    expect(find.text('未登录'), findsOneWidget);
  });

  testWidgets('设置页显示数据源与备份入口', (tester) async {
    await pumpApp(tester, const SettingsScreen());
    await tester.pumpAndSettle();
    expect(find.text('数据源'), findsOneWidget);
    expect(find.text('导出备份'), findsOneWidget);
    // 恢复入口在列表下方，需要滚动后可见。
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('从剪贴板恢复'), findsOneWidget);
  });
}
