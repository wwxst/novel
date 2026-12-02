import 'dart:math';

import 'package:sembast/sembast.dart';

import '../../domain/models/library.dart';
import '../db/app_database.dart';

/// 书签、划线/笔记仓储。
class AnnotationRepository {
  AnnotationRepository(this._db, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;
  final Random _random = Random();

  String _newId(String prefix) =>
      '$prefix-${_clock().microsecondsSinceEpoch}-${_random.nextInt(9999)}';

  // ---------------------------------------------------------------------------
  // 书签
  // ---------------------------------------------------------------------------

  Stream<List<Bookmark>> watchBookmarks(String bookId) {
    return AppDatabase.bookmarks.query().onSnapshots(_db.db).map((records) {
      final items = records
          .map((r) => Bookmark.fromJson(r.value))
          .where((b) => b.bookId == bookId)
          .toList(growable: false);
      return [...items]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    });
  }

  Future<List<Bookmark>> bookmarks(String bookId) async {
    final records = await AppDatabase.bookmarks.find(_db.db);
    final items = records
        .map((r) => Bookmark.fromJson(r.value))
        .where((b) => b.bookId == bookId)
        .toList(growable: false);
    return [...items]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<Bookmark> addBookmark({
    required String bookId,
    required String chapterId,
    required int chapterIndex,
    required String chapterTitle,
    required int paragraphIndex,
    required int charOffsetInParagraph,
    required String snippet,
  }) async {
    final bookmark = Bookmark(
      id: _newId('bm'),
      bookId: bookId,
      chapterId: chapterId,
      chapterIndex: chapterIndex,
      chapterTitle: chapterTitle,
      paragraphIndex: paragraphIndex,
      charOffsetInParagraph: charOffsetInParagraph,
      snippet: snippet,
      createdAt: _clock().millisecondsSinceEpoch,
    );
    await AppDatabase.bookmarks.record(bookmark.id).put(_db.db, bookmark.toJson());
    return bookmark;
  }

  Future<void> removeBookmark(String id) async {
    await AppDatabase.bookmarks.record(id).delete(_db.db);
  }

  // ---------------------------------------------------------------------------
  // 划线/笔记
  // ---------------------------------------------------------------------------

  Stream<List<Highlight>> watchHighlights(String bookId) {
    return AppDatabase.highlights.query().onSnapshots(_db.db).map((records) {
      final items = records
          .map((r) => Highlight.fromJson(r.value))
          .where((h) => h.bookId == bookId)
          .toList(growable: false);
      return [...items]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    });
  }

  Future<List<Highlight>> highlights(String bookId) async {
    final records = await AppDatabase.highlights.find(_db.db);
    final items = records
        .map((r) => Highlight.fromJson(r.value))
        .where((h) => h.bookId == bookId)
        .toList(growable: false);
    return [...items]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  /// 按章取划线（渲染层需要）。
  Future<List<Highlight>> highlightsOfChapter(
    String bookId,
    String chapterId,
  ) async {
    final all = await highlights(bookId);
    return all.where((h) => h.chapterId == chapterId).toList(growable: false);
  }

  Future<Highlight> addHighlight({
    required String bookId,
    required String chapterId,
    required int chapterIndex,
    required String chapterTitle,
    required int paragraphIndex,
    required int startOffset,
    required int endOffset,
    required String text,
    int colorIndex = 0,
    String note = '',
  }) async {
    final highlight = Highlight(
      id: _newId('hl'),
      bookId: bookId,
      chapterId: chapterId,
      chapterIndex: chapterIndex,
      chapterTitle: chapterTitle,
      paragraphIndex: paragraphIndex,
      startOffset: startOffset,
      endOffset: endOffset,
      text: text,
      colorIndex: colorIndex,
      note: note,
      createdAt: _clock().millisecondsSinceEpoch,
    );
    await AppDatabase.highlights
        .record(highlight.id)
        .put(_db.db, highlight.toJson());
    return highlight;
  }

  Future<void> updateHighlightNote(String id, String note) async {
    final record = await AppDatabase.highlights.record(id).get(_db.db);
    if (record == null) return;
    final highlight = Highlight.fromJson(record).copyWith(note: note);
    await AppDatabase.highlights.record(id).put(_db.db, highlight.toJson());
  }

  Future<void> removeHighlight(String id) async {
    await AppDatabase.highlights.record(id).delete(_db.db);
  }
}
