import 'dart:convert';

import 'package:sembast/sembast.dart';

import '../../domain/errors.dart';
import '../../domain/models/chapter.dart';
import '../api/catalog_api.dart';
import '../db/app_database.dart';

/// 章节仓储：目录与正文缓存（正文 TTL 24h，目录 TTL 24h）。
class ChapterRepository {
  ChapterRepository(this._api, this._db, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final CatalogApi _api;
  final AppDatabase _db;
  final DateTime Function() _clock;

  static const Duration ttl = Duration(hours: 24);

  final Map<String, Catalog> _catalogCache = {};
  final Map<String, ChapterContent> _chapterCache = {};

  Future<Catalog> catalog(String bookId, {bool force = false}) async {
    if (!force && _catalogCache.containsKey(bookId)) {
      return _catalogCache[bookId]!;
    }
    final stored = await _readStoredCatalog(bookId);
    if (!force && stored != null) {
      _catalogCache[bookId] = stored;
      return stored;
    }
    try {
      final catalog = await _api.getCatalog(bookId);
      _catalogCache[bookId] = catalog;
      await _storeCatalog(bookId, catalog);
      return catalog;
    } on DataError {
      if (stored != null) return stored;
      rethrow;
    }
  }

  Future<ChapterContent> chapter(
    String bookId,
    String chapterId, {
    bool force = false,
  }) async {
    final key = '$bookId/$chapterId';
    if (!force && _chapterCache.containsKey(key)) {
      return _chapterCache[key]!;
    }
    final stored = await _readStoredChapter(bookId, chapterId);
    if (!force && stored != null) {
      _chapterCache[key] = stored;
      return stored;
    }
    try {
      final chapter = await _api.getChapter(bookId, chapterId);
      _chapterCache[key] = chapter;
      await _storeChapter(bookId, chapter);
      return chapter;
    } on DataError {
      if (stored != null) return stored;
      rethrow;
    }
  }

  /// 已缓存章节 ID（离线可读）。
  Future<Set<String>> cachedChapterIds(String bookId) async {
    final records = await AppDatabase.chapters.find(
      _db.db,
      finder: Finder(filter: Filter.equals('book_id', bookId)),
    );
    return records.map((r) => r.key).toSet();
  }

  /// 清除某本书的正文缓存。
  Future<void> clearBookCache(String bookId) async {
    _chapterCache.removeWhere((k, _) => k.startsWith('$bookId/'));
    _catalogCache.remove(bookId);
    await _db.db.transaction((txn) async {
      await AppDatabase.chapters.delete(
        txn,
        finder: Finder(filter: Filter.equals('book_id', bookId)),
      );
      await AppDatabase.meta
          .record('catalog_$bookId')
          .delete(txn);
    });
  }

  /// 缓存大小（近似：字符数总和）。
  Future<int> cacheSizeBytes() async {
    final records = await AppDatabase.chapters.find(_db.db);
    var total = 0;
    for (final r in records) {
      total += (r.value['payload'] as String?)?.length ?? 0;
    }
    return total;
  }

  Future<Catalog?> _readStoredCatalog(String bookId) async {
    final record = await AppDatabase.meta.record('catalog_$bookId').get(_db.db);
    if (record == null) return null;
    final ts = (record['ts'] as num?)?.toInt() ?? 0;
    final age = _clock().millisecondsSinceEpoch - ts;
    if (age > ttl.inMilliseconds) return null;
    final json = record['payload'] as Map<String, Object?>?;
    if (json == null) return null;
    return Catalog.fromJson(json);
  }

  Future<void> _storeCatalog(String bookId, Catalog catalog) async {
    await AppDatabase.meta.record('catalog_$bookId').put(_db.db, {
      'ts': _clock().millisecondsSinceEpoch,
      'payload': catalog.toJson(),
    });
  }

  Future<ChapterContent?> _readStoredChapter(
    String bookId,
    String chapterId,
  ) async {
    final record = await AppDatabase.chapters.record(chapterId).get(_db.db);
    if (record == null) return null;
    if (record['book_id'] != bookId) return null;
    final ts = (record['ts'] as num?)?.toInt() ?? 0;
    final age = _clock().millisecondsSinceEpoch - ts;
    if (age > ttl.inMilliseconds) return null;
    final payload = record['payload'] as String?;
    if (payload == null) return null;
    return ChapterContent.fromJson(
      jsonDecode(payload) as Map<String, dynamic>,
    );
  }

  Future<void> _storeChapter(String bookId, ChapterContent chapter) async {
    await AppDatabase.chapters.record(chapter.chapterId).put(_db.db, {
      'book_id': bookId,
      'ts': _clock().millisecondsSinceEpoch,
      'payload': jsonEncode(chapter.toJson()),
    });
  }
}
