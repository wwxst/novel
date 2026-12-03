import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:novel/data/api/mock_api.dart';
import 'package:novel/data/db/app_database.dart';
import 'package:novel/data/repositories/annotation_repository.dart';
import 'package:novel/data/repositories/backup_repository.dart';
import 'package:novel/data/repositories/book_repository.dart';
import 'package:novel/data/repositories/chapter_repository.dart';
import 'package:novel/data/repositories/progress_repository.dart';
import 'package:novel/data/repositories/review_repository.dart';
import 'package:novel/data/repositories/search_repository.dart';
import 'package:novel/data/repositories/settings_repository.dart';
import 'package:novel/data/repositories/shelf_repository.dart';
import 'package:novel/domain/errors.dart';
import 'package:novel/domain/models/book.dart';
import 'package:novel/domain/models/reader_settings.dart';

/// 测试用资产加载器：读取 Flutter 资产包内的 mock JSON。
Future<String> assetLoader(String key) => rootBundle.loadString(key);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = await AppDatabase.open(
      factory: databaseFactoryMemory,
      path: 'test.db',
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('MockApi', () {
    test('书籍列表/详情/目录/正文', () async {
      final api = MockApi(assetLoader: assetLoader);
      final books = await api.getBookList(FeedKind.recommend);
      expect(books, isNotEmpty);
      final first = books.first;
      final detail = await api.getBookDetail(first.bookId);
      expect(detail.book.bookId, first.bookId);
      final catalog = await api.getCatalog(first.bookId);
      expect(catalog.chapters, isNotEmpty);
      final chapter =
          await api.getChapter(first.bookId, catalog.chapters.first.chapterId);
      expect(chapter.blocks, isNotEmpty);
    });

    test('搜索命中与空关键词', () async {
      final api = MockApi(assetLoader: assetLoader);
      final hits = await api.search('山海');
      expect(hits, isNotEmpty);
      final empty = await api.search('  ');
      expect(empty, isEmpty);
    });

    test('错误场景抛 DataError', () async {
      final api = MockApi(
        scenario: MockScenario.error,
        assetLoader: assetLoader,
      );
      await expectLater(
        api.getBookList(FeedKind.recommend),
        throwsA(isA<DataError>()),
      );
    });
  });

  group('BookRepository', () {
    test('列表缓存：网络失败后回退本地缓存', () async {
      final api = MockApi(assetLoader: assetLoader);
      final repo = BookRepository(api, db);
      final books = await repo.list(FeedKind.recommend);
      expect(books, isNotEmpty);
      // 换一个会失败的 API，验证回退。
      final failing = MockApi(
        scenario: MockScenario.error,
        assetLoader: assetLoader,
      );
      final fallbackRepo = BookRepository(failing, db);
      final fallback = await fallbackRepo.list(FeedKind.recommend);
      expect(fallback.length, books.length);
    });
  });

  group('ChapterRepository', () {
    test('目录与正文落库后可离线读取', () async {
      final api = MockApi(assetLoader: assetLoader);
      final repo = ChapterRepository(api, db);
      final books = await api.getBookList(FeedKind.recommend);
      final bookId = books.first.bookId;
      final catalog = await repo.catalog(bookId);
      final chapterId = catalog.chapters.first.chapterId;
      await repo.chapter(bookId, chapterId);

      final offline = ChapterRepository(
        MockApi(scenario: MockScenario.error, assetLoader: assetLoader),
        db,
      );
      final offlineCatalog = await offline.catalog(bookId);
      expect(offlineCatalog.chapters.length, catalog.chapters.length);
      final offlineChapter = await offline.chapter(bookId, chapterId);
      expect(offlineChapter.blocks, isNotEmpty);
    });

    test('清除缓存后无法离线读取', () async {
      final api = MockApi(assetLoader: assetLoader);
      final repo = ChapterRepository(api, db);
      final books = await api.getBookList(FeedKind.recommend);
      final bookId = books.first.bookId;
      final catalog = await repo.catalog(bookId);
      await repo.chapter(bookId, catalog.chapters.first.chapterId);
      await repo.clearBookCache(bookId);

      final offline = ChapterRepository(
        MockApi(scenario: MockScenario.error, assetLoader: assetLoader),
        db,
      );
      await expectLater(offline.catalog(bookId), throwsA(isA<DataError>()));
    });
  });

  group('ShelfRepository', () {
    test('加入/移除/置顶/最近阅读', () async {
      final api = MockApi(assetLoader: assetLoader);
      final book = (await api.getBookList(FeedKind.recommend)).first;
      final repo = ShelfRepository(db);
      expect(await repo.contains(book.bookId), isFalse);
      await repo.add(book);
      expect(await repo.contains(book.bookId), isTrue);

      await repo.setPinned(book.bookId, true);
      final shelf = await repo.shelf();
      expect(shelf.first.isPinned, isTrue);

      await repo.touchLastRead(
        bookId: book.bookId,
        chapterTitle: '第1章',
        progress: 0.5,
      );
      final updated = (await repo.shelf()).first;
      expect(updated.lastReadProgress, 0.5);

      await repo.remove(book.bookId);
      expect(await repo.contains(book.bookId), isFalse);
    });

    test('先读后加书架：回填最近阅读章节与进度', () async {
      final api = MockApi(assetLoader: assetLoader);
      final book = (await api.getBookList(FeedKind.recommend)).first;
      final progress = ProgressRepository(db);
      final shelf = ShelfRepository(db);

      await progress.saveNow(
        progress
            .newProgress(
              bookId: book.bookId,
              chapterId: 'c8',
              chapterIndex: 7,
              fingerprint: 'fp',
            )
            .copyWith(pageIndex: 2, bookPageProgress: 0.23),
      );
      await shelf.add(book);

      final item = (await shelf.shelf()).first;
      expect(item.lastReadChapterTitle, 'c8');
      expect(item.lastReadProgress, closeTo(0.23, 1e-9));
      expect(item.lastReadTime, greaterThan(0));
    });

    test('历史记录写入与清空', () async {
      final api = MockApi(assetLoader: assetLoader);
      final book = (await api.getBookList(FeedKind.recommend)).first;
      final repo = ShelfRepository(db);
      await repo.recordHistory(
        book: book,
        chapterTitle: '第1章',
        pageInfoJson: '{}',
      );
      expect((await repo.history()).length, 1);
      await repo.clearHistory();
      expect(await repo.history(), isEmpty);
    });
  });

  group('ProgressRepository', () {
    test('内存置脏 → flush 落库 → 重新读取', () async {
      final repo = ProgressRepository(db);
      final progress = repo.newProgress(
        bookId: 'b1',
        chapterId: 'c1',
        chapterIndex: 0,
        fingerprint: 'fp',
      );
      repo.update(progress.copyWith(pageIndex: 3, chapterProgressRate: 0.4));
      expect(repo.peek('b1')?.pageIndex, 3);
      await repo.flush();
      final loaded = await repo.load('b1');
      expect(loaded?.pageIndex, 3);
      expect(loaded?.chapterProgressRate, 0.4);
      final chapterProgress = await repo.chapterProgresses('b1');
      expect(chapterProgress.length, 1);
    });

    test('进度时间戳单调：后写覆盖前写', () async {
      final repo = ProgressRepository(db);
      final p = repo.newProgress(
        bookId: 'b2',
        chapterId: 'c1',
        chapterIndex: 0,
        fingerprint: 'fp',
      );
      repo.update(p.copyWith(pageIndex: 1));
      await repo.flush();
      repo.update(p.copyWith(pageIndex: 2));
      await repo.flush();
      expect((await repo.load('b2'))?.pageIndex, 2);
    });
  });

  group('SearchRepository', () {
    test('历史去重、上限 20', () async {
      final api = MockApi(assetLoader: assetLoader);
      // 注入递增时钟：连续写入可能落在同一毫秒，排序会不稳定。
      var tick = 0;
      final repo = SearchRepository(
        api,
        db,
        clock: () => DateTime.fromMillisecondsSinceEpoch(1000 + tick++),
      );
      for (var i = 0; i < 25; i++) {
        await repo.saveKeyword('词$i');
      }
      final history = await repo.history();
      expect(history.length, SearchRepository.historyLimit);
      await repo.saveKeyword('词24');
      final again = await repo.history();
      expect(again.first.keyword, '词24');
      expect(again.first.hitCount, 2);
    });
  });

  group('SettingsRepository', () {
    test('默认值与写入后读取', () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = SettingsRepository(prefs);
      expect(repo.readReader().fontSizeDp, 24);
      await repo.writeReader(
        const ReaderSettings(fontSizeDp: 28, themeId: 5),
      );
      final fresh = SettingsRepository(prefs);
      expect(fresh.readReader().fontSizeDp, 28);
      expect(fresh.readReader().themeId, 5);
    });

    test('非法值回退默认', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'reader.settings.v1',
        '{"font_size_dp":999,"line_spacing_mode":99,"theme_id":99}',
      );
      final repo = SettingsRepository(prefs);
      final settings = repo.readReader();
      expect(settings.fontSizeDp, 24);
      expect(settings.lineSpacingMode, 1);
      expect(settings.themeId, 2);
    });
  });

  group('AnnotationRepository', () {
    test('书签与划线增删', () async {
      final repo = AnnotationRepository(db);
      final bookmark = await repo.addBookmark(
        bookId: 'b1',
        chapterId: 'c1',
        chapterIndex: 0,
        chapterTitle: '第1章',
        paragraphIndex: 2,
        charOffsetInParagraph: 10,
        snippet: '摘录',
      );
      expect((await repo.bookmarks('b1')).length, 1);
      await repo.removeBookmark(bookmark.id);
      expect(await repo.bookmarks('b1'), isEmpty);

      final highlight = await repo.addHighlight(
        bookId: 'b1',
        chapterId: 'c1',
        chapterIndex: 0,
        chapterTitle: '第1章',
        paragraphIndex: 3,
        startOffset: 0,
        endOffset: 5,
        text: '划线文本',
      );
      expect((await repo.highlights('b1')).length, 1);
      await repo.updateHighlightNote(highlight.id, '笔记');
      expect((await repo.highlights('b1')).first.note, '笔记');
      await repo.removeHighlight(highlight.id);
      expect(await repo.highlights('b1'), isEmpty);
    });
  });

  group('ReviewRepository', () {
    test('发布、点赞、删除', () async {
      final repo = ReviewRepository(db, MockApi(assetLoader: assetLoader));
      final result = await repo.addReview(
        bookId: 'b1',
        userName: '读者',
        content: '好看',
        score: 5,
      );
      expect(result.remote, isFalse, reason: 'Mock 数据源不得声称已写入服务端');
      expect((await repo.reviews('b1')).length, 1);
      await repo.likeReview(result.review.id);
      expect((await repo.reviews('b1')).first.likeCount, 1);
      await repo.removeReview(result.review.id);
      expect(await repo.reviews('b1'), isEmpty);
    });
  });

  group('BackupRepository', () {
    test('导出 → 清空 → 导入后数据恢复', () async {
      final api = MockApi(assetLoader: assetLoader);
      final book = (await api.getBookList(FeedKind.recommend)).first;
      final shelf = ShelfRepository(db);
      final progress = ProgressRepository(db);
      final annotations = AnnotationRepository(db);
      final backup = BackupRepository(db);

      await shelf.add(book);
      await progress.saveNow(
        progress.newProgress(
          bookId: book.bookId,
          chapterId: 'c1',
          chapterIndex: 0,
          fingerprint: 'fp',
        ),
      );
      await annotations.addBookmark(
        bookId: book.bookId,
        chapterId: 'c1',
        chapterIndex: 0,
        chapterTitle: '第1章',
        paragraphIndex: 0,
        charOffsetInParagraph: 0,
        snippet: 'x',
      );

      final json = await backup.exportJson();
      expect(json, contains('format_version'));

      await backup.clearAll();
      expect(await shelf.shelf(), isEmpty);
      expect(await progress.load(book.bookId), isNull);

      final count = await backup.importJson(json);
      expect(count, greaterThan(0));
      expect((await shelf.shelf()).length, 1);
      expect((await progress.load(book.bookId))?.chapterId, 'c1');
      expect((await annotations.bookmarks(book.bookId)).length, 1);
    });

    test('不支持的版本抛 FormatException', () async {
      final backup = BackupRepository(db);
      await expectLater(
        backup.importJson('{"format_version":999}'),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
