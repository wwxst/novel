import 'package:sembast/sembast.dart';

import '../../domain/models/book.dart';
import '../../domain/models/library.dart';
import '../api/catalog_api.dart';
import '../db/app_database.dart';

/// 搜索仓储：热词、历史（上限 20）、结果。
class SearchRepository {
  SearchRepository(this._api, this._db, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final CatalogApi _api;
  final AppDatabase _db;
  final DateTime Function() _clock;

  static const int historyLimit = 20;

  Future<List<String>> hotWords() => _api.getHotWords();

  Future<List<Book>> search(String keyword) => _api.search(keyword);

  Stream<List<SearchHistory>> watchHistory() {
    return AppDatabase.searchHistory.query().onSnapshots(_db.db).map((records) {
      final items = records
          .map((r) => SearchHistory.fromJson(r.value))
          .toList(growable: false);
      return [...items]..sort((a, b) => b.updateTime.compareTo(a.updateTime));
    });
  }

  Future<List<SearchHistory>> history() async {
    final records = await AppDatabase.searchHistory.find(_db.db);
    final items = records
        .map((r) => SearchHistory.fromJson(r.value))
        .toList(growable: false);
    return [...items]..sort((a, b) => b.updateTime.compareTo(a.updateTime));
  }

  Future<void> saveKeyword(String keyword) async {
    final q = keyword.trim();
    if (q.isEmpty) return;
    final existing = await AppDatabase.searchHistory.record(q).get(_db.db);
    final hitCount = ((existing?['hit_count'] as num?)?.toInt() ?? 0) + 1;
    await AppDatabase.searchHistory.record(q).put(_db.db, {
      'keyword': q,
      'update_time': _clock().millisecondsSinceEpoch,
      'hit_count': hitCount,
    });
    await _trim();
  }

  Future<void> removeKeyword(String keyword) async {
    await AppDatabase.searchHistory.record(keyword).delete(_db.db);
  }

  Future<void> clearHistory() async {
    await AppDatabase.searchHistory.delete(_db.db);
  }

  Future<void> _trim() async {
    final all = await history();
    if (all.length <= historyLimit) return;
    for (final item in all.sublist(historyLimit)) {
      await AppDatabase.searchHistory.record(item.keyword).delete(_db.db);
    }
  }
}
