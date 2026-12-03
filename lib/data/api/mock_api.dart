import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../../domain/errors.dart';
import '../../domain/models/book.dart';
import '../../domain/models/chapter.dart';
import '../../domain/models/library.dart';
import 'catalog_api.dart';

/// Mock 场景：normal / empty / error / slow。
enum MockScenario { normal, empty, error, slow }

/// 基于打包 JSON 的 Mock 实现。
///
/// 资产路径与既有 182 份 JSON 契约一致（`assets/mock/...`）。
/// 场景通过 [MockScenario] 控制空态/错误态/慢加载，供 UI 三态验收。
class MockApi implements CatalogApi {
  MockApi({
    this.scenario = MockScenario.normal,
    Future<String> Function(String key)? assetLoader,
  }) : _assetLoader = assetLoader ?? rootBundle.loadString;

  MockScenario scenario;
  final Future<String> Function(String key) _assetLoader;
  final Map<String, dynamic> _jsonCache = {};
  List<Book>? _booksCache;
  List<String>? _hotWordsCache;
  List<RankTab>? _rankTabsCache;

  Future<void> _delay() async {
    if (scenario == MockScenario.slow) {
      await Future<void>.delayed(const Duration(milliseconds: 1200));
    } else {
      await Future<void>.delayed(const Duration(milliseconds: 120));
    }
    if (scenario == MockScenario.error) {
      throw const DataError(DataErrorKind.network, message: 'mock error');
    }
  }

  Future<dynamic> _loadJson(String path) async {
    if (_jsonCache.containsKey(path)) return _jsonCache[path];
    try {
      final raw = await _assetLoader('assets/mock/$path');
      final decoded = jsonDecode(raw);
      _jsonCache[path] = decoded;
      return decoded;
    } on DataError {
      rethrow;
    } catch (e) {
      throw DataError(DataErrorKind.parse, message: path, cause: e);
    }
  }

  @override
  Future<List<Book>> getBookList(FeedKind kind) async {
    await _delay();
    if (scenario == MockScenario.empty) return const [];
    final books = await _allBooks();
    switch (kind) {
      case FeedKind.recommend:
        return books;
      case FeedKind.novel:
        return books.where((b) => b.tags.contains('听书')).toList();
      case FeedKind.finish:
        return books.where((b) => b.isFinish).toList();
      case FeedKind.rank:
      case FeedKind.category:
        return books;
    }
  }

  Future<List<Book>> _allBooks() async {
    if (_booksCache != null) return _booksCache!;
    final raw = await _loadJson('books/index.json') as List<dynamic>;
    _booksCache = raw
        .map((e) => Book.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    return _booksCache!;
  }

  @override
  Future<BookDetail> getBookDetail(String bookId) async {
    await _delay();
    final raw = await _loadJson('books/$bookId.json');
    if (raw == null) throw const DataError(DataErrorKind.notFound);
    return BookDetail.fromJson(raw as Map<String, dynamic>);
  }

  @override
  Future<Catalog> getCatalog(String bookId) async {
    await _delay();
    final raw = await _loadJson('chapters/$bookId/index.json');
    return Catalog.fromJson(raw as Map<String, dynamic>);
  }

  @override
  Future<ChapterContent> getChapter(String bookId, String chapterId) async {
    await _delay();
    final raw = await _loadJson('chapters/$bookId/$chapterId.json');
    return ChapterContent.fromJson(raw as Map<String, dynamic>);
  }

  @override
  Future<List<RankTab>> getRankTabs() async {
    await _delay();
    if (_rankTabsCache != null) return _rankTabsCache!;
    final raw = await _loadJson('ranks/tabs.json') as List<dynamic>;
    _rankTabsCache = raw
        .map((e) => RankTab.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    return _rankTabsCache!;
  }

  @override
  Future<RankList> getRank(String tabId) async {
    await _delay();
    final raw = await _loadJson('ranks/$tabId.json');
    return RankList.fromJson(raw as Map<String, dynamic>);
  }

  @override
  Future<List<Book>> search(String keyword) async {
    await _delay();
    final q = keyword.trim();
    if (q.isEmpty) return const [];
    if (scenario == MockScenario.empty) return const [];
    final books = await _allBooks();
    // 优先使用索引；索引缺失时按字段兜底。
    try {
      final raw = await _loadJson('search/index.json') as Map<String, dynamic>;
      final index = raw['index'] as Map<String, dynamic>? ?? const {};
      final hits = <String>{};
      for (final entry in index.entries) {
        if (entry.key.contains(q)) {
          hits.addAll((entry.value as List).map((e) => e.toString()));
        }
      }
      if (hits.isNotEmpty) {
        return books.where((b) => hits.contains(b.bookId)).toList();
      }
    } catch (_) {
      // 索引缺失时静默回退字段匹配。
    }
    return books
        .where((b) =>
            b.name.contains(q) ||
            b.author.contains(q) ||
            b.category.contains(q) ||
            b.tags.any((t) => t.contains(q)) ||
            b.abstraction.contains(q))
        .toList();
  }

  @override
  Future<List<String>> getHotWords() async {
    await _delay();
    if (_hotWordsCache != null) return _hotWordsCache!;
    final raw = await _loadJson('search/hot_words.json') as List<dynamic>;
    _hotWordsCache =
        raw.map((e) => e.toString()).toList(growable: false);
    return _hotWordsCache!;
  }

  /// 内置演示数据不含书评：返回空列表，由仓储合并本地书评。
  @override
  Future<List<Review>> getReviews(String bookId) async {
    await _delay();
    return const [];
  }
}
