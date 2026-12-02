import 'package:sembast/sembast.dart';

import '../../domain/errors.dart';
import '../../domain/models/book.dart';
import '../api/catalog_api.dart';
import '../db/app_database.dart';

/// 书籍仓储：网络（Mock/远端）优先，失败回退本地缓存。
class BookRepository {
  BookRepository(this._api, this._db);

  final CatalogApi _api;
  final AppDatabase _db;

  final Map<FeedKind, List<Book>> _feedCache = {};
  final Map<String, BookDetail> _detailCache = {};

  Future<List<Book>> list(FeedKind kind, {bool force = false}) async {
    if (!force && _feedCache.containsKey(kind)) return _feedCache[kind]!;
    try {
      final books = await _api.getBookList(kind);
      _feedCache[kind] = books;
      await _cacheBooks(books);
      return books;
    } on DataError {
      final fallback = await cachedMany(
        (await AppDatabase.books.find(_db.db)).map((r) => r.key),
      );
      if (fallback.isNotEmpty) return fallback;
      rethrow;
    }
  }

  Future<BookDetail> detail(String bookId, {bool force = false}) async {
    if (!force && _detailCache.containsKey(bookId)) {
      return _detailCache[bookId]!;
    }
    try {
      final detail = await _api.getBookDetail(bookId);
      _detailCache[bookId] = detail;
      await _cacheBooks([detail.book]);
      return detail;
    } on DataError {
      final fallback = await cached(bookId);
      if (fallback != null) {
        return BookDetail(
          book: fallback,
          categorySchema: const [],
          catalogSummary: CatalogSummary(
            totalChapters: fallback.serialCount,
            isFinish: fallback.isFinish,
          ),
        );
      }
      rethrow;
    }
  }

  Future<List<RankTab>> rankTabs() => _api.getRankTabs();

  Future<RankList> rank(String tabId) async {
    final raw = await _api.getRank(tabId);
    // 补齐书籍引用，避免 UI 再查一次。
    final all = await _allCachedOrFetched();
    final byId = {for (final b in all) b.bookId: b};
    return RankList(
      tabId: raw.tabId,
      pageSize: raw.pageSize,
      pages: raw.pages
          .map((p) => RankPage(
                page: p.page,
                items: p.items
                    .map((i) => byId.containsKey(i.bookId)
                        ? i.withBook(byId[i.bookId]!)
                        : i)
                    .toList(growable: false),
              ))
          .toList(growable: false),
    );
  }

  Future<List<Book>> _allCachedOrFetched() async {
    if (_feedCache.containsKey(FeedKind.recommend)) {
      return _feedCache[FeedKind.recommend]!;
    }
    try {
      return await list(FeedKind.recommend);
    } on DataError {
      return cachedMany(
        (await AppDatabase.books.find(_db.db)).map((r) => r.key),
      );
    }
  }

  Future<List<Book>> searchBooks(String keyword) => _api.search(keyword);

  Future<List<String>> hotWords() => _api.getHotWords();

  Future<Book?> cached(String bookId) async {
    final record = await AppDatabase.books.record(bookId).get(_db.db);
    if (record == null) return null;
    return Book.fromJson(record);
  }

  Future<List<Book>> cachedMany(Iterable<String> ids) async {
    final idList = ids.toList(growable: false);
    if (idList.isEmpty) return const [];
    // sembast 的 records(...).get 返回 List<V?>（值而非快照），过滤缺失项。
    final values = await AppDatabase.books.records(idList).get(_db.db);
    return values
        .whereType<Map<String, Object?>>()
        .map(Book.fromJson)
        .toList(growable: false);
  }

  Future<void> _cacheBooks(List<Book> books) async {
    await _db.db.transaction((txn) async {
      for (final book in books) {
        await AppDatabase.books.record(book.bookId).put(txn, book.toJson());
      }
    });
  }

  /// 清空内存缓存（设置变化/调试用）。
  void invalidate() {
    _feedCache.clear();
    _detailCache.clear();
  }
}
