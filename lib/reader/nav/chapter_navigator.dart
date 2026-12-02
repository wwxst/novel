/// 翻页边界计算（纯 Dart，无 Flutter 依赖）。
library;

enum TurnDirection { prev, next }

/// 一次翻页请求的结果。
sealed class PageTurnResult {
  const PageTurnResult();
}

/// 章内翻页。
class SameChapter extends PageTurnResult {
  const SameChapter(this.pageIndex);
  final int pageIndex;
}

/// 进入下一章，从第 0 页开始。
class NextChapter extends PageTurnResult {
  const NextChapter(this.chapterIndex, [this.pageIndex = 0]);
  final int chapterIndex;
  final int pageIndex;
}

/// 进入上一章；pageIndex = -1 表示「上一章最后一页」。
class PreviousChapter extends PageTurnResult {
  const PreviousChapter(this.chapterIndex, [this.pageIndex = -1]);
  final int chapterIndex;
  final int pageIndex;
}

/// 翻页越界提示。
class Boundary extends PageTurnResult {
  const Boundary(this.message);
  final String message;
}

class ChapterNavigator {
  const ChapterNavigator._();

  static const String messageFirstPage = '已到第一页';
  static const String messageLastPage = '已到最后一页';

  static PageTurnResult turn({
    required TurnDirection direction,
    required int currentChapterIndex,
    required int currentPageIndex,
    required int pageCount,
    required int totalChapters,
  }) {
    if (totalChapters <= 0 ||
        currentChapterIndex < 0 ||
        currentChapterIndex >= totalChapters) {
      return const Boundary(messageFirstPage);
    }
    if (pageCount <= 0 || currentPageIndex < 0 || currentPageIndex >= pageCount) {
      // 无效分页结果（空章）：按章边界处理，避免越界崩溃
      if (direction == TurnDirection.next) {
        return currentChapterIndex + 1 < totalChapters
            ? NextChapter(currentChapterIndex + 1)
            : const Boundary(messageLastPage);
      }
      return currentChapterIndex - 1 >= 0
          ? PreviousChapter(currentChapterIndex - 1)
          : const Boundary(messageFirstPage);
    }
    switch (direction) {
      case TurnDirection.next:
        if (currentPageIndex + 1 < pageCount) {
          return SameChapter(currentPageIndex + 1);
        }
        if (currentChapterIndex + 1 < totalChapters) {
          return NextChapter(currentChapterIndex + 1);
        }
        return const Boundary(messageLastPage);
      case TurnDirection.prev:
        if (currentPageIndex - 1 >= 0) {
          return SameChapter(currentPageIndex - 1);
        }
        if (currentChapterIndex - 1 >= 0) {
          return PreviousChapter(currentChapterIndex - 1);
        }
        return const Boundary(messageFirstPage);
    }
  }
}
