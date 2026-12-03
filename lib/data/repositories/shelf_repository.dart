import 'package:sembast/sembast.dart';

import '../../domain/models/book.dart';
import '../../domain/models/library.dart';
import '../db/app_database.dart';

/// 书架仓储：书架条目与阅读历史。
class ShelfRepository {
  ShelfRepository(this._db, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;

  /// 观察书架（按置顶、最近阅读排序）。
  Stream<List<BookshelfItem>> watchShelf() {
    return AppDatabase.shelf.query().onSnapshots(_db.db).map(_sortShelf);
  }

  Future<List<BookshelfItem>> shelf() async {
    final records = await AppDatabase.shelf.find(_db.db);
    return _sortShelf(records);
  }

  List<BookshelfItem> _sortShelf(
    List<RecordSnapshot<String, Map<String, Object?>>> records,
  ) {
    final items = records
        .map((r) => BookshelfItem.fromJson(r.value))
        .toList(growable: false);
    final sorted = [...items]..sort((a, b) {
        if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
        if (a.isPinned && b.isPinned) {
          return b.pinnedTime.compareTo(a.pinnedTime);
        }
        final aTime = a.lastReadTime > 0 ? a.lastReadTime : a.addTimeMs;
        final bTime = b.lastReadTime > 0 ? b.lastReadTime : b.addTimeMs;
        return bTime.compareTo(aTime);
      });
    return sorted;
  }

  Future<bool> contains(String bookId) async =>
      await AppDatabase.shelf.record(bookId).get(_db.db) != null;

  Future<void> add(Book book) async {
    final now = _clock().millisecondsSinceEpoch;
    // 已有阅读进度时回填，避免「先读后加书架」显示未读。
    final progress = await AppDatabase.progress
        .record(book.bookId)
        .get(_db.db);
    final chapterTitle = progress?['chapter_id'] as String? ?? '';
    final progressRate =
        (progress?['book_page_progress'] as num?)?.toDouble() ?? 0.0;
    final lastReadTime = (progress?['ms_timestamp'] as num?)?.toInt() ?? 0;
    await AppDatabase.shelf.record(book.bookId).put(_db.db, {
      'book_id': book.bookId,
      'add_type': 0,
      'add_time_ms': now,
      'is_pinned': false,
      'pinned_time': 0,
      'is_asterisked': false,
      'is_chased_updates': false,
      'booklist_id': '',
      'sort_index': 0,
      'last_read_time': lastReadTime,
      'book_name': book.name,
      'author_name': book.author,
      'cover_url': book.coverUrl,
      'color_dominate': book.colorDominate,
      'last_chapter_title': book.lastChapterTitle,
      'last_read_chapter_title': chapterTitle,
      'last_read_progress': progressRate,
    });
  }

  Future<void> remove(String bookId) async {
    await AppDatabase.shelf.record(bookId).delete(_db.db);
  }

  Future<void> setPinned(String bookId, bool pinned) async {
    final record = await AppDatabase.shelf.record(bookId).get(_db.db);
    if (record == null) return;
    await AppDatabase.shelf.record(bookId).update(_db.db, {
      'is_pinned': pinned,
      'pinned_time': pinned ? _clock().millisecondsSinceEpoch : 0,
    });
  }

  Future<void> setAsterisked(String bookId, bool value) async {
    final record = await AppDatabase.shelf.record(bookId).get(_db.db);
    if (record == null) return;
    await AppDatabase.shelf.record(bookId).update(
      _db.db,
      {'is_asterisked': value},
    );
  }

  Future<void> setChasedUpdates(String bookId, bool value) async {
    final record = await AppDatabase.shelf.record(bookId).get(_db.db);
    if (record == null) return;
    await AppDatabase.shelf.record(bookId).update(
      _db.db,
      {'is_chased_updates': value},
    );
  }

  /// 阅读时更新书架冗余信息（最近阅读时间/章节/进度）。
  Future<void> touchLastRead({
    required String bookId,
    required String chapterTitle,
    required double progress,
  }) async {
    final record = await AppDatabase.shelf.record(bookId).get(_db.db);
    if (record == null) return;
    await AppDatabase.shelf.record(bookId).update(_db.db, {
      'last_read_time': _clock().millisecondsSinceEpoch,
      'last_read_chapter_title': chapterTitle,
      'last_read_progress': progress,
    });
  }

  // ---------------------------------------------------------------------------
  // 阅读历史
  // ---------------------------------------------------------------------------

  Future<void> recordHistory({
    required Book book,
    required String chapterTitle,
    required String pageInfoJson,
  }) async {
    final now = _clock().millisecondsSinceEpoch;
    await AppDatabase.history.record(book.bookId).put(_db.db, {
      'book_id': book.bookId,
      'book_name': book.name,
      'author_name': book.author,
      'cover_url': book.coverUrl,
      'book_type': 0,
      'resource': chapterTitle,
      'page_info_json': pageInfoJson,
      'read_time': now,
      'is_delete': false,
      'color_dominate': book.colorDominate,
    });
  }

  Stream<List<ReadingHistory>> watchHistory() {
    return AppDatabase.history.query().onSnapshots(_db.db).map((records) {
      final items = records
          .map((r) => ReadingHistory.fromJson(r.value))
          .where((h) => !h.isDelete)
          .toList(growable: false);
      return [...items]..sort((a, b) => b.readTime.compareTo(a.readTime));
    });
  }

  Future<List<ReadingHistory>> history() async {
    final records = await AppDatabase.history.find(_db.db);
    final items = records
        .map((r) => ReadingHistory.fromJson(r.value))
        .where((h) => !h.isDelete)
        .toList(growable: false);
    return [...items]..sort((a, b) => b.readTime.compareTo(a.readTime));
  }

  Future<void> removeHistory(String bookId) async {
    await AppDatabase.history.record(bookId).delete(_db.db);
  }

  Future<void> clearHistory() async {
    await AppDatabase.history.delete(_db.db);
  }
}
