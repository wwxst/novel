import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:novel/app/app_theme.dart';
import 'package:novel/bootstrap/app_graph.dart';
import 'package:novel/bootstrap/providers.dart';
import 'package:novel/data/db/app_database.dart';
import 'package:novel/features/book_detail/book_reviews_section.dart';

/// 详情页书评区回归测试。
///
/// 覆盖模拟器上发现的缺陷：写书评对话框在关闭动画期间被提前 dispose
/// TextEditingController，触发 `_dependents.isEmpty` 框架断言并整屏报错。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  disableSembastCooperator();

  late AppGraph graph;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    graph = await AppGraph.create(
      database: await AppDatabase.open(
        factory: databaseFactoryMemory,
        path: 'reviews-widget-test.db',
      ),
      prefs: await SharedPreferences.getInstance(),
      startAutoFlush: false,
    );
  });

  tearDown(() async {
    await graph.dispose();
  });

  testWidgets('写书评：发布后列表出现该条，且无框架异常', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appGraphProvider.overrideWithValue(graph)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: SingleChildScrollView(
              child: BookReviewsSection(bookId: 'b1'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('还没有书评，来写第一条吧'), findsOneWidget);

    await tester.tap(find.text('写书评'));
    await tester.pumpAndSettle();
    expect(find.text('发布'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '节奏很好，值得一读');
    await tester.pump();
    await tester.tap(find.text('发布'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('节奏很好，值得一读'), findsOneWidget);
  });

  testWidgets('取消不写入任何书评', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appGraphProvider.overrideWithValue(graph)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: SingleChildScrollView(
              child: BookReviewsSection(bookId: 'b2'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('写书评'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '不发了');
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(await graph.reviews.reviews('b2'), isEmpty);
  });
}
