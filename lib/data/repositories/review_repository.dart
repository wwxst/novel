import 'dart:convert';
import 'dart:math';

import 'package:sembast/sembast.dart';

import '../../domain/errors.dart';
import '../../domain/models/library.dart';
import '../api/catalog_api.dart';
import '../api/remote_api.dart';
import '../db/app_database.dart';

/// 书评仓储。
///
/// 数据源为自有服务端时，列表来自后端并落本地缓存；发布/点赞走后端。
/// 后端不可用（或未登录）时降级为本地书评，并在返回值中标记 `remote: false`，
/// UI 据此提示「仅保存在本机」，不伪造云端成功。
class ReviewRepository {
  ReviewRepository(
    this._db,
    this._api, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final CatalogApi _api;
  final DateTime Function() _clock;
  final Random _random = Random();

  /// 每本书只在本次进程内拉取一次远端列表，避免滚动时重复请求。
  final Set<String> _refreshed = {};

  Stream<List<Review>> watchReviews(String bookId) {
    _refreshOnce(bookId);
    return AppDatabase.reviews
        .query()
        .onSnapshots(_db.db)
        .map((records) => _sorted(records, bookId));
  }

  Future<List<Review>> reviews(String bookId) async {
    final records = await AppDatabase.reviews.find(_db.db);
    return _sorted(records, bookId);
  }

  List<Review> _sorted(List<RecordSnapshot<String, Map<String, Object?>>> rows,
      String bookId) {
    final items = rows
        .map((r) => Review.fromJson(r.value))
        .where((r) => r.bookId == bookId)
        .toList(growable: false);
    return [...items]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  void _refreshOnce(String bookId) {
    if (_refreshed.contains(bookId)) return;
    _refreshed.add(bookId);
    // 远端拉取失败保留本地缓存；用户仍可离线查看已缓存书评。
    refresh(bookId).catchError((Object _) => <Review>[]);
  }

  /// 从数据源拉取并合并（远端为准，保留本地 isMine 标记）。
  Future<List<Review>> refresh(String bookId) async {
    final remote = await _api.getReviews(bookId);
    if (remote.isEmpty) return reviews(bookId);
    await mergeRemote(remote);
    return reviews(bookId);
  }

  /// 发布书评。
  ///
  /// `remote == true` 表示已写入服务端；`false` 表示后端不可用/未登录，
  /// 仅保存在本机（UI 必须据此提示，不能显示"已同步"）。
  Future<({Review review, bool remote})> addReview({
    required String bookId,
    required String userName,
    required String content,
    required int score,
    bool isMine = true,
  }) async {
    final api = _api;
    if (api is RemoteApi) {
      try {
        final remote = (await api.postReview(
          bookId: bookId,
          content: content,
          score: score,
        ))
            .copyWithMine(true);
        await AppDatabase.reviews.record(remote.id).put(_db.db, remote.toJson());
        return (review: remote, remote: true);
      } on DataError catch (e) {
        if (e.kind != DataErrorKind.unauthorized &&
            e.kind != DataErrorKind.network) {
          rethrow;
        }
        // 未登录/离线：落本地，UI 提示仅本机可见。
      }
    }
    final review = Review(
      id: 'rv-${_clock().microsecondsSinceEpoch}-${_random.nextInt(9999)}',
      bookId: bookId,
      userName: userName,
      content: content,
      score: score,
      likeCount: 0,
      createdAt: _clock().millisecondsSinceEpoch,
      isMine: isMine,
    );
    await AppDatabase.reviews.record(review.id).put(_db.db, review.toJson());
    return (review: review, remote: false);
  }

  /// 点赞；后端可用时以后端计数为准。
  Future<void> likeReview(String id) async {
    final api = _api;
    if (api is RemoteApi) {
      try {
        final count = await api.likeReview(id);
        await AppDatabase.reviews.record(id).update(_db.db, {
          'like_count': count,
        });
        return;
      } on DataError catch (e) {
        if (e.kind != DataErrorKind.unauthorized &&
            e.kind != DataErrorKind.network) {
          rethrow;
        }
      }
    }
    final record = await AppDatabase.reviews.record(id).get(_db.db);
    if (record == null) return;
    final current = (record['like_count'] as num?)?.toInt() ?? 0;
    await AppDatabase.reviews.record(id).update(_db.db, {
      'like_count': current + 1,
    });
  }

  Future<void> removeReview(String id) async {
    await AppDatabase.reviews.record(id).delete(_db.db);
  }

  /// 从后端拉取的书评批量落库（保留本地 isMine）。
  Future<void> mergeRemote(List<Review> remote) async {
    await _db.db.transaction((txn) async {
      for (final review in remote) {
        final existing = await AppDatabase.reviews.record(review.id).get(txn);
        final isMine = existing?['is_mine'] == true;
        await AppDatabase.reviews
            .record(review.id)
            .put(txn, review.copyWithMine(isMine).toJson());
      }
    });
  }

  /// 导出为 JSON（备份用）。
  Future<String> exportJson(String bookId) async {
    final items = await reviews(bookId);
    return jsonEncode(items.map((r) => r.toJson()).toList());
  }
}
