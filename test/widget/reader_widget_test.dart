import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:novel/app/app_theme.dart';
import 'package:novel/bootstrap/app_graph.dart';
import 'package:novel/bootstrap/providers.dart';
import 'package:novel/data/db/app_database.dart';
import 'package:novel/features/reader/reader_screen.dart';
import 'package:novel/reader/layout/position_restorer.dart';
import 'package:novel/reader/ui/pager.dart';

/// 阅读器 Widget 测试。
///
/// 与其它页面测试分文件：阅读器需要 runAsync 预热真实资产 I/O，
/// 与 fake-async 的页面测试混跑会互相阻塞。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  disableSembastCooperator();

  late AppGraph graph;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    graph = await AppGraph.create(
      database: await AppDatabase.open(
        factory: databaseFactoryMemory,
        path: 'reader-widget-test.db',
      ),
      prefs: await SharedPreferences.getInstance(),
      startAutoFlush: false,
    );
  });

  tearDown(() async {
    await graph.dispose();
  });

  testWidgets('阅读器渲染正文并可翻页', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);

    // 预热资产与缓存（真实异步 I/O 在 runAsync 中完成），
    // 之后 widget 加载只剩内存命中与 fake timer。
    await tester.runAsync(() async {
      await graph.books.detail('9000000000000000001');
      final catalog = await graph.chapters.catalog('9000000000000000001');
      await graph.chapters.chapter(
        '9000000000000000001',
        catalog.chapters.first.chapterId,
      );
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appGraphProvider.overrideWithValue(graph)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const ReaderScreen(bookId: '9000000000000000001'),
        ),
      ),
    );
    // 阅读器加载走真实异步 I/O（资产/数据库）：交替 runAsync 与 pump，
    // 让资产读取、分页和 setState 都有机会完成。
    for (var round = 0; round < 8; round++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 400));
      });
      await tester.pump(const Duration(milliseconds: 100));
      if (find.byType(ReaderPager).evaluate().isNotEmpty) break;
    }

    // 正文由 CustomPainter 绘制，不在 widget 树中。
    // 断言：进入阅读态（ReaderPager 存在）、无错误态、无加载中。
    expect(find.byType(ReaderPager), findsOneWidget);
    expect(find.text('加载失败，请稍后重试'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    // 横向滑动翻页
    await tester.drag(find.byType(ReaderPager), const Offset(-400, 0));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  });

  testWidgets('从划线锚点进入时定位到对应章节', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);

    late String chapterId;
    await tester.runAsync(() async {
      await graph.books.detail('9000000000000000001');
      final catalog = await graph.chapters.catalog('9000000000000000001');
      chapterId = catalog.chapters[2].chapterId;
      await graph.chapters.chapter('9000000000000000001', chapterId);
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appGraphProvider.overrideWithValue(graph)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: ReaderScreen(
            bookId: '9000000000000000001',
            initialChapterId: chapterId,
            initialAnchor: ProgressAnchor(
              chapterId: chapterId,
              paragraphIndex: 2,
              charOffsetInParagraph: 0,
            ),
            initialAnchorIsContentIndex: true,
          ),
        ),
      ),
    );
    for (var round = 0; round < 8; round++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 400));
      });
      await tester.pump(const Duration(milliseconds: 100));
      if (find.byType(ReaderPager).evaluate().isNotEmpty) break;
    }

    expect(find.byType(ReaderPager), findsOneWidget);
    // 页脚显示章标题（第 3 章），证明没有退回第 1 章。
    expect(find.textContaining('第3章'), findsWidgets);
  });
}
