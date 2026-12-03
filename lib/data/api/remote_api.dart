import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/errors.dart';
import '../../domain/models/book.dart';
import '../../domain/models/chapter.dart';
import '../../domain/models/library.dart';
import 'catalog_api.dart';

/// 真实后端 API 客户端（与 backend/ 的 HTTP 服务对接）。
class RemoteApi implements CatalogApi {
  RemoteApi({
    required this.baseUrl,
    http.Client? client,
    this.authToken = '',
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;
  final String authToken;

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        if (authToken.isNotEmpty) 'Authorization': 'Bearer $authToken',
      };

  Future<dynamic> _get(String path, [Map<String, String>? query]) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    try {
      final response = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 15));
      if (response.statusCode == 404) {
        throw const DataError(DataErrorKind.notFound);
      }
      if (response.statusCode == 401) {
        throw const DataError(DataErrorKind.unauthorized);
      }
      if (response.statusCode >= 500) {
        throw DataError(
          DataErrorKind.server,
          message: 'HTTP ${response.statusCode}',
        );
      }
      if (response.statusCode != 200) {
        throw DataError(
          DataErrorKind.server,
          message: 'HTTP ${response.statusCode}',
        );
      }
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on DataError {
      rethrow;
    } catch (e) {
      throw DataError(DataErrorKind.network, message: path, cause: e);
    }
  }

  @override
  Future<List<Book>> getBookList(FeedKind kind) async {
    final raw = await _get('/api/v1/books', {'feed': kind.name});
    return (raw as List)
        .map((e) => Book.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  @override
  Future<BookDetail> getBookDetail(String bookId) async {
    final raw = await _get('/api/v1/books/$bookId');
    return BookDetail.fromJson(raw as Map<String, dynamic>);
  }

  @override
  Future<Catalog> getCatalog(String bookId) async {
    final raw = await _get('/api/v1/books/$bookId/catalog');
    return Catalog.fromJson(raw as Map<String, dynamic>);
  }

  @override
  Future<ChapterContent> getChapter(String bookId, String chapterId) async {
    final raw = await _get('/api/v1/books/$bookId/chapters/$chapterId');
    return ChapterContent.fromJson(raw as Map<String, dynamic>);
  }

  @override
  Future<List<RankTab>> getRankTabs() async {
    final raw = await _get('/api/v1/ranks');
    return (raw as List)
        .map((e) => RankTab.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  @override
  Future<RankList> getRank(String tabId) async {
    final raw = await _get('/api/v1/ranks/$tabId');
    return RankList.fromJson(raw as Map<String, dynamic>);
  }

  @override
  Future<List<Book>> search(String keyword) async {
    final raw = await _get('/api/v1/search', {'q': keyword});
    final data = raw as Map<String, dynamic>;
    return ((data['books'] as List?) ?? const [])
        .map((e) => Book.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  @override
  Future<List<String>> getHotWords() async {
    final raw = await _get('/api/v1/search/hot');
    return ((raw as Map<String, dynamic>)['words'] as List? ?? const [])
        .map((e) => e.toString())
        .toList(growable: false);
  }

  @override
  Future<List<Review>> getReviews(String bookId) async {
    final raw = await _get('/api/v1/reviews/$bookId');
    return (raw as List)
        .map((e) => Review.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  /// 发布书评（需登录；未登录时后端返回 401）。
  Future<Review> postReview({
    required String bookId,
    required String content,
    required int score,
  }) async {
    final uri = Uri.parse('$baseUrl/api/v1/reviews/$bookId');
    try {
      final response = await _client
          .post(
            uri,
            headers: {
              ..._headers,
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'content': content, 'score': score}),
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode == 401) {
        throw const DataError(DataErrorKind.unauthorized);
      }
      if (response.statusCode != 200) {
        throw DataError(
          DataErrorKind.server,
          message: 'HTTP ${response.statusCode}',
        );
      }
      return Review.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    } on DataError {
      rethrow;
    } catch (e) {
      throw DataError(DataErrorKind.network, message: '/reviews', cause: e);
    }
  }

  /// 点赞（需登录）。
  Future<int> likeReview(String reviewId) async {
    final uri = Uri.parse('$baseUrl/api/v1/reviews/$reviewId/like');
    try {
      final response = await _client
          .post(uri, headers: _headers)
          .timeout(const Duration(seconds: 15));
      if (response.statusCode == 401) {
        throw const DataError(DataErrorKind.unauthorized);
      }
      if (response.statusCode != 200) {
        throw DataError(
          DataErrorKind.server,
          message: 'HTTP ${response.statusCode}',
        );
      }
      final data =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return (data['like_count'] as num?)?.toInt() ?? 0;
    } on DataError {
      rethrow;
    } catch (e) {
      throw DataError(DataErrorKind.network, message: '/reviews/like', cause: e);
    }
  }
}
