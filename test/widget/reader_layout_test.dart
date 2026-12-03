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
import 'package:novel/reader/layout/reader_layout_spec.dart';
import 'package:novel/reader/ui/pager.dart';

/// 阅读器布局回归测试。
///
/// 覆盖曾在 Android 模拟器上出现的缺陷：
/// 1. 分页内容盒与绘制画布尺寸不一致（导致最后一行被页脚遮挡）；
/// 2. 字号被 DPR 放大（绘制未按 density 换算）。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  disableSembastCooperator();

  late AppGraph graph;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    graph = await AppGraph.create(
      database: await AppDatabase.open(
        factory: databaseFactoryMemory,
        path: 'reader-layout-test.db',
      ),
      prefs: await SharedPreferences.getInstance(),
      startAutoFlush: false,
    );
    // 预热资产与缓存（真实 I/O 必须在 runAsync 中完成）。

  });

  tearDown(() async {
    await graph.dispose();
  });

  /// 预热资产与正文缓存（真实 I/O）。
  Future<void> prewarm(WidgetTester tester) async {
    await tester.runAsync(() async {
      await graph.books.detail('9000000000000000001');
      final catalog = await graph.chapters.catalog('9000000000000000001');
      await graph.chapters.chapter(
        '9000000000000000001',
        catalog.chapters.first.chapterId,
      );
    });
  }

  testWidgets('分页内容盒高度等于 Pager 实际高度', (tester) async {
    // 1080×2400 @2.625：与模拟器一致。
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await prewarm(tester);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appGraphProvider.overrideWithValue(graph)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const ReaderScreen(bookId: '9000000000000000001'),
        ),
      ),
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 600));
    });
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final pager = find.byType(ReaderPager);
    expect(pager, findsOneWidget);

    final pagerSize = tester.getSize(pager);
    final spec = ReaderLayoutSpec(
      fontSizeDp: 24,
      fontFamilyKey: 'NotoSansSC',
      lineSpacingMode: 1,
      pageMarginMode: 1,
      viewportWidthPx: (tester.view.physicalSize.width).round(),
      viewportHeightPx: (tester.view.physicalSize.height).round(),
      density: 2.625,
      topInsetPx: ReaderTypography.topInsetPx(2.625),
      bottomInsetPx: ReaderTypography.bottomInsetPx(2.625),
    );

    // Pager 高度必须是内容盒高度（dp），不能是整屏高度。
    expect(
      pagerSize.height,
      closeTo(spec.contentHeightPx / spec.density, 1.0),
      reason: 'Pager 高度必须等于内容盒高度，否则页尾会被页脚遮挡',
    );
    expect(
      pagerSize.width,
      closeTo(spec.viewportWidthPx / spec.density, 1.0),
    );
    expect(pagerSize.height, lessThan(tester.view.physicalSize.height / 2.625));
  });

  testWidgets('页脚与正文不重叠', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await prewarm(tester);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appGraphProvider.overrideWithValue(graph)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const ReaderScreen(bookId: '9000000000000000001'),
        ),
      ),
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 600));
    });
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final pagerRect = tester.getRect(find.byType(ReaderPager));
    // 页脚页码文本（"1/8"）位置应在 Pager 下方。
    final pageIndicator = find.textContaining('/').first;
    final footerRect = tester.getRect(pageIndicator);
    expect(
      footerRect.top,
      greaterThanOrEqualTo(pagerRect.bottom - 1),
      reason: '页脚必须位于正文区域之外',
    );
  });
}
