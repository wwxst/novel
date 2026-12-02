import 'dart:async';

import 'package:sembast/sembast.dart';

import '../../domain/models/library.dart';
import '../db/app_database.dart';

/// 阅读进度仓储。
///
/// 落库策略：翻页只更新内存并置脏；[startAutoFlush] 每 20s 聚合落库；
/// 切章/退后台/退出阅读器调用 [flush] 强制落库。
class ProgressRepository {
  ProgressRepository(this._db, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;

  final Map<String, ReadingProgress> _dirty = {};
  Timer? _timer;
  static const Duration flushInterval = Duration(seconds: 20);

  /// 当前内存中的最新进度（含未落库）。
  ReadingProgress? peek(String bookId) => _dirty[bookId];

  Stream<ReadingProgress?> watch(String bookId) {
    return AppDatabase.progress
        .record(bookId)
        .onSnapshot(_db.db)
        .map((s) => s == null ? null : ReadingProgress.fromJson(s.value));
  }

  Future<ReadingProgress?> load(String bookId) async {
    if (_dirty.containsKey(bookId)) return _dirty[bookId];
    final record = await AppDatabase.progress.record(bookId).get(_db.db);
    if (record == null) return null;
    return ReadingProgress.fromJson(record);
  }

  /// 更新进度（只写内存，置脏）。
  void update(ReadingProgress progress) {
    _dirty[progress.bookId] = progress;
  }

  Future<void> flush() async {
    if (_dirty.isEmpty) return;
    final pending = Map<String, ReadingProgress>.from(_dirty);
    _dirty.clear();
    await _db.db.transaction((txn) async {
      for (final progress in pending.values) {
        await AppDatabase.progress
            .record(progress.bookId)
            .put(txn, progress.toJson());
        await AppDatabase.chapterProgress
            .record('${progress.bookId}/${progress.chapterId}')
            .put(txn, {
          'book_id': progress.bookId,
          'chapter_id': progress.chapterId,
          'chapter_progress_rate': progress.chapterProgressRate,
          'is_finished': progress.chapterProgressRate >= 0.999,
          'updated_at': progress.msTimestamp,
        });
      }
    });
  }

  Future<void> saveNow(ReadingProgress progress) async {
    _dirty[progress.bookId] = progress;
    await flush();
  }

  void startAutoFlush() {
    _timer?.cancel();
    _timer = Timer.periodic(flushInterval, (_) => flush());
  }

  void stopAutoFlush() {
    _timer?.cancel();
    _timer = null;
  }

  Future<List<ChapterProgress>> chapterProgresses(String bookId) async {
    final records = await AppDatabase.chapterProgress.find(_db.db);
    return records
        .where((r) => r.value['book_id'] == bookId)
        .map((r) => ChapterProgress.fromJson(r.value))
        .toList(growable: false);
  }

  Future<String?> lastChapterId(String bookId) async =>
      (await load(bookId))?.chapterId;

  /// 创建一条初始进度。
  ReadingProgress newProgress({
    required String bookId,
    required String chapterId,
    required int chapterIndex,
    required String fingerprint,
    String deviceId = '',
    int bookType = 0,
    int genreType = 0,
  }) =>
      ReadingProgress(
        bookId: bookId,
        chapterId: chapterId,
        chapterIndex: chapterIndex,
        pageIndex: 0,
        paragraphIndex: 0,
        lineInParagraphOffset: 0,
        charOffsetInParagraph: 0,
        charOffsetInChapter: 0,
        bookPageProgress: 0,
        chapterProgressRate: 0,
        layoutFingerprint: fingerprint,
        bookType: bookType,
        genreType: genreType,
        updateState: 'local',
        msTimestamp: _clock().millisecondsSinceEpoch,
        deviceId: deviceId,
      );

  /// 清空某本书的进度（书架删除时）。
  Future<void> clear(String bookId) async {
    _dirty.remove(bookId);
    await AppDatabase.progress.record(bookId).delete(_db.db);
    final records = await AppDatabase.chapterProgress.find(_db.db);
    for (final r in records.where((r) => r.value['book_id'] == bookId)) {
      await AppDatabase.chapterProgress.record(r.key).delete(_db.db);
    }
  }
}
