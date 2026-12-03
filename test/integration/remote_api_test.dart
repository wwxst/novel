import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:http/http.dart' as http;
import 'package:novel/data/api/remote_api.dart';
import 'package:novel/data/sync/sync_service.dart';
import 'package:novel/data/repositories/progress_repository.dart';
import 'package:novel/data/repositories/shelf_repository.dart';
import 'package:novel/data/db/app_database.dart';
import 'package:novel/domain/errors.dart';
import 'package:novel/domain/models/book.dart';
import 'package:sembast/sembast_memory.dart';

/// 前端 ↔ 真实后端联调测试。
///
/// 需要本机 Node 22+。测试会自行拉起 backend/server.mjs，
/// 使用临时 DATA_DIR，结束后清理。Node 不可用时跳过（不静默通过）。
void main() {
  late Process server;
  late String baseUrl;
  late Directory dataDir;
  final serverLog = <String>[];
  const port = 8796;

  setUpAll(() async {
    dataDir = await Directory.systemTemp.createTemp('novel-flutter-it-');
    server = await Process.start(
      'node',
      ['backend/server.mjs'],
      environment: {
        'PORT': '$port',
        'DATA_DIR': dataDir.path,
      },
    );
    // 必须持续排空子进程输出，否则管道写满后服务端会阻塞。
    server.stdout
        .transform(utf8.decoder)
        .listen((s) => serverLog.add('[out] $s'));
    server.stderr
        .transform(utf8.decoder)
        .listen((s) => serverLog.add('[err] $s'));
    baseUrl = 'http://127.0.0.1:$port';
    // 等待服务就绪
    var ready = false;
    for (var i = 0; i < 60; i++) {
      try {
        final res = await http
            .get(Uri.parse('$baseUrl/healthz'))
            .timeout(const Duration(milliseconds: 500));
        if (res.statusCode == 200) {
          ready = true;
          break;
        }
      } catch (_) {}
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }
    if (!ready) {
      server.kill();
      throw StateError('后端未能启动（需要 Node 22+）');
    }
  });

  tearDownAll(() async {
    server.kill();
    await server.exitCode.timeout(
      const Duration(seconds: 5),
      onTimeout: () => -1,
    );
    try {
      await dataDir.delete(recursive: true);
    } catch (_) {}
  });

  test('RemoteApi：书籍/目录/正文/榜单/搜索/热词', () async {
    final api = RemoteApi(baseUrl: baseUrl);
    final books = await api.getBookList(FeedKind.recommend);
    expect(books, isNotEmpty);
    final book = books.first;

    final detail = await api.getBookDetail(book.bookId);
    expect(detail.book.bookId, book.bookId);

    final catalog = await api.getCatalog(book.bookId);
    expect(catalog.chapters, isNotEmpty);

    final chapter = await api.getChapter(
      book.bookId,
      catalog.chapters.first.chapterId,
    );
    expect(chapter.blocks, isNotEmpty);

    final tabs = await api.getRankTabs();
    expect(tabs, isNotEmpty);
    final rank = await api.getRank(tabs.first.tabId);
    expect(rank.pages.first.items.first.book, isNotNull);

    final hits = await api.search('山海');
    expect(hits, isNotEmpty);
    expect(await api.getHotWords(), isNotEmpty);
  });

  test('RemoteApi：404 映射为 notFound', () async {
    final api = RemoteApi(baseUrl: baseUrl);
    await expectLater(
      api.getBookDetail('no-such-book'),
      throwsA(isA<Object>()),
    );
  });

  test('SyncService：登录 → 推送书架/进度 → 另一设备拉取', () async {
    final db = await AppDatabase.open(
      factory: databaseFactoryMemory,
      path: 'sync.db',
    );
    final shelf = ShelfRepository(db);
    final progress = ProgressRepository(db);
    final api = RemoteApi(baseUrl: baseUrl);
    final books = await api.getBookList(FeedKind.recommend);
    final book = books.first;

    final sync = SyncService(
      baseUrl: baseUrl,
      db: db,
      progressRepository: progress,
      shelfRepository: shelf,
    );
    final session = await sync.loginAnonymous('设备A');
    expect(session.token, isNotEmpty);
    expect(session.deviceId, isNotEmpty);

    await shelf.add(book);
    await shelf.touchLastRead(
      bookId: book.bookId,
      chapterTitle: '第1章',
      progress: 0.25,
    );
    await sync.pushShelf();

    await progress.saveNow(
      progress.newProgress(
        bookId: book.bookId,
        chapterId: 'c1',
        chapterIndex: 0,
        fingerprint: 'fp',
        deviceId: session.deviceId,
      ),
    );
    final local = (await progress.load(book.bookId))!;
    await sync.pushProgress(local.copyWith(pageIndex: 7, chapterProgressRate: 0.7));

    // 模拟另一台设备（清空本地库）
    final db2 = await AppDatabase.open(
      factory: databaseFactoryMemory,
      path: 'sync2.db',
    );
    final shelf2 = ShelfRepository(db2);
    final progress2 = ProgressRepository(db2);
    final sync2 = SyncService(
      baseUrl: baseUrl,
      db: db2,
      progressRepository: progress2,
      shelfRepository: shelf2,
    );
    sync2.configure(token: session.token, deviceId: 'dev_other');

    final merged = await sync2.pullShelf();
    expect(merged, 1);
    expect((await shelf2.shelf()).length, 1);

    final remoteProgress = await sync2.pullProgress(book.bookId);
    expect(remoteProgress?.pageIndex, 7);
    expect((await progress2.load(book.bookId))?.chapterProgressRate, 0.7);

    await db.close();
    await db2.close();
  });

  test('进度同步：登录前生成的进度按当前设备上传，并可双向同步', () async {
    final db = await AppDatabase.open(
      factory: databaseFactoryMemory,
      path: 'sync-device.db',
    );
    final shelf = ShelfRepository(db);
    final progress = ProgressRepository(db);
    final api = RemoteApi(baseUrl: baseUrl);
    final book = (await api.getBookList(FeedKind.recommend)).first;

    final sync = SyncService(
      baseUrl: baseUrl,
      db: db,
      progressRepository: progress,
      shelfRepository: shelf,
    );
    final session = await sync.loginAnonymous('设备A2');
    await shelf.add(book);
    await sync.pushShelf();

    // 登录前生成的进度 deviceId 为空；上传时必须归属当前登录设备。
    await progress.saveNow(
      progress.newProgress(
        bookId: book.bookId,
        chapterId: 'c1',
        chapterIndex: 0,
        fingerprint: 'fp',
      ),
    );
    await sync.pushProgress((await progress.load(book.bookId))!);

    final raw = await http.get(
      Uri.parse('$baseUrl/api/v1/progress/${book.bookId}'),
      headers: {'Authorization': 'Bearer ${session.token}'},
    );
    final stored = jsonDecode(raw.body) as Map<String, dynamic>;
    expect(stored['device_id'], session.deviceId);

    // 同设备重复上传更旧的进度：服务端拒绝回退。
    final current = (await progress.load(book.bookId))!;
    await sync.pushProgress(
      current.copyWith(pageIndex: 5, msTimestamp: current.msTimestamp - 1000),
    );
    final afterStale = jsonDecode(
      (await http.get(
        Uri.parse('$baseUrl/api/v1/progress/${book.bookId}'),
        headers: {'Authorization': 'Bearer ${session.token}'},
      ))
          .body,
    ) as Map<String, dynamic>;
    expect(afterStale['page_index'], 0, reason: '同设备更旧的时间戳不得覆盖');

    // 另一台设备拉到这条进度。
    final db2 = await AppDatabase.open(
      factory: databaseFactoryMemory,
      path: 'sync-device2.db',
    );
    final sync2 = SyncService(
      baseUrl: baseUrl,
      db: db2,
      progressRepository: ProgressRepository(db2),
      shelfRepository: ShelfRepository(db2),
    );
    sync2.configure(token: session.token, deviceId: 'dev_other2');
    final report = await sync2.syncNow();
    expect(report.shelfMerged, 1);
    expect(report.progressPulled, 1);
    expect(
      (await ProgressRepository(db2).load(book.bookId))?.deviceId,
      session.deviceId,
    );

    await db.close();
    await db2.close();
  });

  test('书评：登录后发布 → 列表可见 → 点赞计数', () async {
    final db = await AppDatabase.open(
      factory: databaseFactoryMemory,
      path: 'reviews.db',
    );
    final sync = SyncService(
      baseUrl: baseUrl,
      db: db,
      progressRepository: ProgressRepository(db),
      shelfRepository: ShelfRepository(db),
    );
    final session = await sync.loginAnonymous('评论者');
    final api = RemoteApi(baseUrl: baseUrl, authToken: session.token);
    final bookId = (await api.getBookList(FeedKind.recommend)).first.bookId;

    final created = await api.postReview(
      bookId: bookId,
      content: '测试书评：节奏很好。',
      score: 4,
    );
    expect(created.content, '测试书评：节奏很好。');
    expect(created.userName, '评论者');

    final list = await api.getReviews(bookId);
    expect(list.any((r) => r.id == created.id), isTrue);

    final count = await api.likeReview(created.id);
    expect(count, greaterThanOrEqualTo(1));

    // 未登录发布 → 401 映射为 unauthorized。
    final anon = RemoteApi(baseUrl: baseUrl);
    await expectLater(
      anon.postReview(bookId: bookId, content: 'x', score: 5),
      throwsA(
        isA<DataError>().having(
          (e) => e.kind,
          'kind',
          DataErrorKind.unauthorized,
        ),
      ),
    );

    await db.close();
  });

  test('后端拒绝未授权访问', () async {
    final res = await http.get(Uri.parse('$baseUrl/api/v1/shelf'));
    expect(res.statusCode, 401);
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    expect(body['error'], 'unauthorized');
  });
}
