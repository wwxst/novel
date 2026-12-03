import '../../domain/models/book.dart';
import '../../domain/models/chapter.dart';
import '../../domain/models/library.dart';

/// 内容 API 抽象。Mock 与远端实现共用同一接口。
abstract class CatalogApi {
  Future<List<Book>> getBookList(FeedKind kind);
  Future<BookDetail> getBookDetail(String bookId);
  Future<Catalog> getCatalog(String bookId);
  Future<ChapterContent> getChapter(String bookId, String chapterId);
  Future<List<RankTab>> getRankTabs();
  Future<RankList> getRank(String tabId);
  Future<List<Book>> search(String keyword);
  Future<List<String>> getHotWords();

  /// 书评列表（未登录可读）。返回空列表表示该数据源不提供书评。
  Future<List<Review>> getReviews(String bookId);
}
