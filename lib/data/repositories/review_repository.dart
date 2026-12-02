import 'dart:convert';
import 'dart:math';

import 'package:sembast/sembast.dart';

import '../../domain/models/library.dart';
import '../db/app_database.dart';

/// 书评仓储。
///
/// 本地书评立即写入；配置了后端时由同步服务上传（见 backend/README）。
class ReviewRepository {
  ReviewRepository(this._db, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;
  final Random _random = Random();

  Stream<List<Review>> watchReviews(String bookId) {
    return AppDatabase.reviews.query().onSnapshots(_db.db).map((records) {
      final items = records
          .map((r) => Review.fromJson(r.value))
          .where((r) => r.bookId == bookId)
          .toList(growable: false);
      return [...items]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    });
  }

  Future<List<Review>> reviews(String bookId) async {
    final records = await AppDatabase.reviews.find(_db.db);
    final items = records
        .map((r) => Review.fromJson(r.value))
        .where((r) => r.bookId == bookId)
        .toList(growable: false);
    return [...items]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<Review> addReview({
    required String bookId,
    required String userName,
    required String content,
    required int score,
    bool isMine = true,
  }) async {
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
    return review;
  }

  Future<void> likeReview(String id) async {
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

  /// 从后端拉取的书评批量落库（同步用）。
  Future<void> mergeRemote(List<Review> remote) async {
    await _db.db.transaction((txn) async {
      for (final review in remote) {
        await AppDatabase.reviews
            .record(review.id)
            .put(txn, review.toJson());
      }
    });
  }

  /// 导出为 JSON（备份用）。
  Future<String> exportJson(String bookId) async {
    final items = await reviews(bookId);
    return jsonEncode(items.map((r) => r.toJson()).toList());
  }
}
