import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../bootstrap/app_graph.dart';
import '../data/repositories/download_repository.dart';
import '../domain/models/book.dart';
import '../domain/models/library.dart';
import '../domain/models/reader_settings.dart';
import '../domain/models/chapter.dart';

/// 应用装配图（启动时 override）。
final appGraphProvider = Provider<AppGraph>((ref) {
  throw StateError('AppGraph 未注入：main() 必须 override appGraphProvider');
});

/// 阅读设置（可写）。
final readerSettingsProvider =
    NotifierProvider<ReaderSettingsNotifier, ReaderSettings>(
  ReaderSettingsNotifier.new,
);

class ReaderSettingsNotifier extends Notifier<ReaderSettings> {
  @override
  ReaderSettings build() => ref.read(appGraphProvider).settings.readReader();

  Future<void> update(ReaderSettings settings) async {
    state = settings;
    await ref.read(appGraphProvider).settings.writeReader(settings);
  }

  Future<void> setFontSize(int value) => update(state.copyWith(fontSizeDp: value));
  Future<void> setLineSpacing(int value) =>
      update(state.copyWith(lineSpacingMode: value));
  Future<void> setPageMargin(int value) =>
      update(state.copyWith(pageMarginMode: value));
  Future<void> setTheme(int value) => update(state.copyWith(themeId: value));
  Future<void> setPageTurnMode(int value) =>
      update(state.copyWith(pageTurnMode: value));
  Future<void> setJustify(bool value) => update(state.copyWith(justify: value));
  Future<void> setKeepScreenOn(bool value) =>
      update(state.copyWith(keepScreenOn: value));
  Future<void> setProgressDisplayType(int value) =>
      update(state.copyWith(progressDisplayType: value));
  Future<void> setVolumeKeyPageTurn(bool value) =>
      update(state.copyWith(volumeKeyPageTurn: value));
}

/// 应用设置（可写）。
final appSettingsProvider = NotifierProvider<AppSettingsNotifier, AppSettings>(
  AppSettingsNotifier.new,
);

class AppSettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.read(appGraphProvider).settings.readApp();

  Future<void> update(AppSettings settings) async {
    state = settings;
    await ref.read(appGraphProvider).settings.writeApp(settings);
  }

  Future<void> setSkinMode(String value) =>
      update(state.copyWith(skinMode: value));
  Future<void> setBootGateDone(bool value) =>
      update(state.copyWith(bootGateDone: value));
  Future<void> setDataSource(String value) =>
      update(state.copyWith(dataSource: value));
  Future<void> setMockScenario(String value) =>
      update(state.copyWith(mockScenario: value));
  Future<void> setSession({
    required String token,
    required String deviceId,
    required String nickname,
  }) =>
      update(state.copyWith(
        authToken: token,
        deviceId: deviceId,
        nickname: nickname,
      ));
  Future<void> logout() => update(state.copyWith(authToken: ''));
}

/// 书城信息流。
final feedProvider = FutureProvider.family<List<Book>, FeedKind>(
  (ref, kind) => ref.read(appGraphProvider).books.list(kind),
);

/// 书籍详情。
final bookDetailProvider = FutureProvider.family<BookDetail, String>(
  (ref, bookId) => ref.read(appGraphProvider).books.detail(bookId),
);

/// 目录。
final catalogProvider = FutureProvider.family<Catalog, String>(
  (ref, bookId) => ref.read(appGraphProvider).chapters.catalog(bookId),
);

/// 章节正文。
final chapterProvider =
    FutureProvider.family<ChapterContent, ({String bookId, String chapterId})>(
  (ref, args) =>
      ref.read(appGraphProvider).chapters.chapter(args.bookId, args.chapterId),
);

/// 书架（实时）。
final shelfStreamProvider = StreamProvider<List<BookshelfItem>>(
  (ref) => ref.read(appGraphProvider).shelf.watchShelf(),
);

/// 是否在书架中（实时）。
final inShelfProvider = StreamProvider.family<bool, String>((ref, bookId) {
  return ref.read(appGraphProvider).shelf.watchShelf().map(
        (items) => items.any((i) => i.bookId == bookId),
      );
});

/// 阅读历史。
final historyStreamProvider = StreamProvider<List<ReadingHistory>>(
  (ref) => ref.read(appGraphProvider).shelf.watchHistory(),
);

/// 阅读进度（实时：阅读器落库后详情页立即刷新）。
final progressProvider = StreamProvider.family<ReadingProgress?, String>(
  (ref, bookId) => ref.read(appGraphProvider).progress.watch(bookId),
);

/// 搜索热词。
final hotWordsProvider = FutureProvider<List<String>>(
  (ref) => ref.read(appGraphProvider).search.hotWords(),
);

/// 搜索历史。
final searchHistoryStreamProvider = StreamProvider<List<SearchHistory>>(
  (ref) => ref.read(appGraphProvider).search.watchHistory(),
);

/// 搜索结果。
final searchResultsProvider = FutureProvider.family<List<Book>, String>(
  (ref, keyword) => ref.read(appGraphProvider).search.search(keyword),
);

/// 榜单 tab。
final rankTabsProvider = FutureProvider<List<RankTab>>(
  (ref) => ref.read(appGraphProvider).books.rankTabs(),
);

/// 榜单内容。
final rankProvider = FutureProvider.family<RankList, String>(
  (ref, tabId) => ref.read(appGraphProvider).books.rank(tabId),
);

/// 书评。
final reviewsProvider = StreamProvider.family<List<Review>, String>(
  (ref, bookId) => ref.read(appGraphProvider).reviews.watchReviews(bookId),
);

/// 书签。
final bookmarksProvider = StreamProvider.family<List<Bookmark>, String>(
  (ref, bookId) => ref.read(appGraphProvider).annotations.watchBookmarks(bookId),
);

/// 划线。
final highlightsProvider = StreamProvider.family<List<Highlight>, String>(
  (ref, bookId) => ref.read(appGraphProvider).annotations.watchHighlights(bookId),
);

/// 下载状态（实时）。
final downloadStateProvider =
    StreamProvider.family<BookDownloadState, String>(
  (ref, bookId) => ref.read(appGraphProvider).downloads.watch(bookId),
);
