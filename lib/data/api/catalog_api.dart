import '../../domain/models/book.dart';
import '../../domain/models/chapter.dart';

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
}
