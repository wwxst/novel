import 'dart:async';

import 'package:sembast/sembast.dart';

import '../db/app_database.dart';
import 'chapter_repository.dart';

/// 章节下载状态。
enum DownloadStatus { none, downloading, done, failed }

/// 一本书的下载进度快照。
class BookDownloadState {
  const BookDownloadState({
    required this.bookId,
    required this.total,
    required this.done,
    required this.failed,
    required this.downloading,
    this.lastError,
  });

  final String bookId;
  final int total;
  final int done;
  final int failed;
  final bool downloading;
  final String? lastError;

  double get progress => total == 0 ? 0 : done / total;
  bool get isComplete => total > 0 && done == total;
}

/// 离线下载管理：整本下载、进度跟踪、失败重试、缓存统计与清理。
class DownloadRepository {
  DownloadRepository(this._chapters, this._db);

  final ChapterRepository _chapters;
  final AppDatabase _db;

  final Map<String, BookDownloadState> _states = {};
  final StreamController<BookDownloadState> _controller =
      StreamController<BookDownloadState>.broadcast();
  final Map<String, bool> _cancelled = {};

  Stream<BookDownloadState> watch(String bookId) async* {
    final current = _states[bookId];
    if (current != null) yield current;
    yield* _controller.stream.where((s) => s.bookId == bookId);
  }

  BookDownloadState? stateOf(String bookId) => _states[bookId];

  /// 下载整本书（逐章落库）。
  Future<BookDownloadState> downloadBook(
    String bookId, {
    void Function(int done, int total)? onProgress,
  }) async {
    if (_states[bookId]?.downloading == true) return _states[bookId]!;
    _cancelled[bookId] = false;
    final catalog = await _chapters.catalog(bookId);
    var state = BookDownloadState(
      bookId: bookId,
      total: catalog.chapters.length,
      done: 0,
      failed: 0,
      downloading: true,
    );
    _emit(state);
    for (final meta in catalog.chapters) {
      if (_cancelled[bookId] == true) break;
      try {
        await _chapters.chapter(bookId, meta.chapterId, force: true);
        state = BookDownloadState(
          bookId: bookId,
          total: state.total,
          done: state.done + 1,
          failed: state.failed,
          downloading: true,
        );
      } catch (e) {
        state = BookDownloadState(
          bookId: bookId,
          total: state.total,
          done: state.done,
          failed: state.failed + 1,
          downloading: true,
          lastError: e.toString(),
        );
      }
      _emit(state);
      onProgress?.call(state.done, state.total);
    }
    state = BookDownloadState(
      bookId: bookId,
      total: state.total,
      done: state.done,
      failed: state.failed,
      downloading: false,
      lastError: state.lastError,
    );
    _emit(state);
    return state;
  }

  void cancel(String bookId) {
    _cancelled[bookId] = true;
  }

  /// 重试失败章节。
  Future<BookDownloadState> retryFailed(String bookId) async {
    final previous = _states[bookId];
    if (previous == null) return downloadBook(bookId);
    return downloadBook(bookId);
  }

  Future<void> removeDownload(String bookId) async {
    await _chapters.clearBookCache(bookId);
    _states.remove(bookId);
  }

  Future<int> totalCacheBytes() => _chapters.cacheSizeBytes();

  Future<void> clearAllCache() async {
    final books = await AppDatabase.chapters.find(_db.db);
    final bookIds = books.map((r) => r.value['book_id']).toSet();
    for (final id in bookIds) {
      if (id is String) await _chapters.clearBookCache(id);
    }
    _states.clear();
  }

  void _emit(BookDownloadState state) {
    _states[state.bookId] = state;
    if (!_controller.isClosed) _controller.add(state);
  }

  Future<void> dispose() => _controller.close();
}
