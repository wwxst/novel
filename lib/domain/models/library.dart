/// 书架、历史、进度与搜索领域模型（纯 Dart）。
library;

/// 书架条目。
class BookshelfItem {
  const BookshelfItem({
    required this.bookId,
    required this.addType,
    required this.addTimeMs,
    required this.isPinned,
    required this.pinnedTime,
    required this.isAsterisked,
    required this.isChasedUpdates,
    required this.booklistId,
    required this.sortIndex,
    required this.lastReadTime,
    this.bookName = '',
    this.authorName = '',
    this.coverUrl = '',
    this.colorDominate = '#999999',
    this.lastChapterTitle = '',
    this.lastReadChapterTitle = '',
    this.lastReadProgress = 0,
  });

  final String bookId;
  final int addType;
  final int addTimeMs;
  final bool isPinned;
  final int pinnedTime;
  final bool isAsterisked;
  final bool isChasedUpdates;
  final String booklistId;
  final int sortIndex;
  final int lastReadTime;

  // 冗余展示字段（避免书架每次 join 书籍表）。
  final String bookName;
  final String authorName;
  final String coverUrl;
  final String colorDominate;
  final String lastChapterTitle;
  final String lastReadChapterTitle;
  final double lastReadProgress;

  factory BookshelfItem.fromJson(Map<String, dynamic> json) => BookshelfItem(
        bookId: json['book_id'] as String,
        addType: (json['add_type'] as num?)?.toInt() ?? 0,
        addTimeMs: (json['add_time_ms'] as num?)?.toInt() ?? 0,
        isPinned: json['is_pinned'] == true,
        pinnedTime: (json['pinned_time'] as num?)?.toInt() ?? 0,
        isAsterisked: json['is_asterisked'] == true,
        isChasedUpdates: json['is_chased_updates'] == true,
        booklistId: json['booklist_id'] as String? ?? '',
        sortIndex: (json['sort_index'] as num?)?.toInt() ?? 0,
        lastReadTime: (json['last_read_time'] as num?)?.toInt() ?? 0,
        bookName: json['book_name'] as String? ?? '',
        authorName: json['author_name'] as String? ?? '',
        coverUrl: json['cover_url'] as String? ?? '',
        colorDominate: json['color_dominate'] as String? ?? '#999999',
        lastChapterTitle: json['last_chapter_title'] as String? ?? '',
        lastReadChapterTitle:
            json['last_read_chapter_title'] as String? ?? '',
        lastReadProgress: (json['last_read_progress'] as num?)?.toDouble() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'book_id': bookId,
        'add_type': addType,
        'add_time_ms': addTimeMs,
        'is_pinned': isPinned,
        'pinned_time': pinnedTime,
        'is_asterisked': isAsterisked,
        'is_chased_updates': isChasedUpdates,
        'booklist_id': booklistId,
        'sort_index': sortIndex,
        'last_read_time': lastReadTime,
        'book_name': bookName,
        'author_name': authorName,
        'cover_url': coverUrl,
        'color_dominate': colorDominate,
        'last_chapter_title': lastChapterTitle,
        'last_read_chapter_title': lastReadChapterTitle,
        'last_read_progress': lastReadProgress,
      };

  BookshelfItem copyWith({
    bool? isPinned,
    int? pinnedTime,
    bool? isAsterisked,
    bool? isChasedUpdates,
    String? booklistId,
    int? sortIndex,
    int? lastReadTime,
    String? lastReadChapterTitle,
    double? lastReadProgress,
  }) =>
      BookshelfItem(
        bookId: bookId,
        addType: addType,
        addTimeMs: addTimeMs,
        isPinned: isPinned ?? this.isPinned,
        pinnedTime: pinnedTime ?? this.pinnedTime,
        isAsterisked: isAsterisked ?? this.isAsterisked,
        isChasedUpdates: isChasedUpdates ?? this.isChasedUpdates,
        booklistId: booklistId ?? this.booklistId,
        sortIndex: sortIndex ?? this.sortIndex,
        lastReadTime: lastReadTime ?? this.lastReadTime,
        bookName: bookName,
        authorName: authorName,
        coverUrl: coverUrl,
        colorDominate: colorDominate,
        lastChapterTitle: lastChapterTitle,
        lastReadChapterTitle: lastReadChapterTitle ?? this.lastReadChapterTitle,
        lastReadProgress: lastReadProgress ?? this.lastReadProgress,
      );
}

/// 阅读历史条目。
class ReadingHistory {
  const ReadingHistory({
    required this.bookId,
    required this.bookName,
    required this.authorName,
    required this.coverUrl,
    required this.bookType,
    required this.resource,
    required this.pageInfoJson,
    required this.readTime,
    required this.isDelete,
    this.colorDominate = '#999999',
  });

  final String bookId;
  final String bookName;
  final String authorName;
  final String coverUrl;
  final int bookType;
  final String resource;
  final String pageInfoJson;
  final int readTime;
  final bool isDelete;
  final String colorDominate;

  factory ReadingHistory.fromJson(Map<String, dynamic> json) => ReadingHistory(
        bookId: json['book_id'] as String,
        bookName: json['book_name'] as String? ?? '',
        authorName: json['author_name'] as String? ?? '',
        coverUrl: json['cover_url'] as String? ?? '',
        bookType: (json['book_type'] as num?)?.toInt() ?? 0,
        resource: json['resource'] as String? ?? '',
        pageInfoJson: json['page_info_json'] as String? ?? '',
        readTime: (json['read_time'] as num?)?.toInt() ?? 0,
        isDelete: json['is_delete'] == true,
        colorDominate: json['color_dominate'] as String? ?? '#999999',
      );

  Map<String, dynamic> toJson() => {
        'book_id': bookId,
        'book_name': bookName,
        'author_name': authorName,
        'cover_url': coverUrl,
        'book_type': bookType,
        'resource': resource,
        'page_info_json': pageInfoJson,
        'read_time': readTime,
        'is_delete': isDelete,
        'color_dominate': colorDominate,
      };
}

/// 阅读进度（锚点为数据资产）。
class ReadingProgress {
  const ReadingProgress({
    required this.bookId,
    required this.chapterId,
    required this.chapterIndex,
    required this.pageIndex,
    required this.paragraphIndex,
    required this.lineInParagraphOffset,
    required this.charOffsetInParagraph,
    required this.charOffsetInChapter,
    required this.bookPageProgress,
    required this.chapterProgressRate,
    required this.layoutFingerprint,
    required this.bookType,
    required this.genreType,
    required this.updateState,
    required this.msTimestamp,
    required this.deviceId,
  });

  final String bookId;
  final String chapterId;
  final int chapterIndex;
  final int pageIndex;
  final int paragraphIndex;
  final int lineInParagraphOffset;
  final int charOffsetInParagraph;
  final int charOffsetInChapter;
  final double bookPageProgress;
  final double chapterProgressRate;
  final String layoutFingerprint;
  final int bookType;
  final int genreType;
  final String updateState;
  final int msTimestamp;
  final String deviceId;

  factory ReadingProgress.fromJson(Map<String, dynamic> json) =>
      ReadingProgress(
        bookId: json['book_id'] as String,
        chapterId: json['chapter_id'] as String? ?? '',
        chapterIndex: (json['chapter_index'] as num?)?.toInt() ?? 0,
        pageIndex: (json['page_index'] as num?)?.toInt() ?? 0,
        paragraphIndex: (json['paragraph_index'] as num?)?.toInt() ?? 0,
        lineInParagraphOffset:
            (json['line_in_paragraph_offset'] as num?)?.toInt() ?? 0,
        charOffsetInParagraph:
            (json['char_offset_in_paragraph'] as num?)?.toInt() ?? 0,
        charOffsetInChapter:
            (json['char_offset_in_chapter'] as num?)?.toInt() ?? 0,
        bookPageProgress:
            (json['book_page_progress'] as num?)?.toDouble() ?? 0,
        chapterProgressRate:
            (json['chapter_progress_rate'] as num?)?.toDouble() ?? 0,
        layoutFingerprint: json['layout_fingerprint'] as String? ?? '',
        bookType: (json['book_type'] as num?)?.toInt() ?? 0,
        genreType: (json['genre_type'] as num?)?.toInt() ?? 0,
        updateState: json['update_state'] as String? ?? 'synced',
        msTimestamp: (json['ms_timestamp'] as num?)?.toInt() ?? 0,
        deviceId: json['device_id'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'book_id': bookId,
        'chapter_id': chapterId,
        'chapter_index': chapterIndex,
        'page_index': pageIndex,
        'paragraph_index': paragraphIndex,
        'line_in_paragraph_offset': lineInParagraphOffset,
        'char_offset_in_paragraph': charOffsetInParagraph,
        'char_offset_in_chapter': charOffsetInChapter,
        'book_page_progress': bookPageProgress,
        'chapter_progress_rate': chapterProgressRate,
        'layout_fingerprint': layoutFingerprint,
        'book_type': bookType,
        'genre_type': genreType,
        'update_state': updateState,
        'ms_timestamp': msTimestamp,
        'device_id': deviceId,
      };

  ReadingProgress copyWith({
    String? chapterId,
    int? chapterIndex,
    int? pageIndex,
    int? paragraphIndex,
    int? lineInParagraphOffset,
    int? charOffsetInParagraph,
    int? charOffsetInChapter,
    double? bookPageProgress,
    double? chapterProgressRate,
    String? layoutFingerprint,
    String? updateState,
    int? msTimestamp,
  }) =>
      ReadingProgress(
        bookId: bookId,
        chapterId: chapterId ?? this.chapterId,
        chapterIndex: chapterIndex ?? this.chapterIndex,
        pageIndex: pageIndex ?? this.pageIndex,
        paragraphIndex: paragraphIndex ?? this.paragraphIndex,
        lineInParagraphOffset:
            lineInParagraphOffset ?? this.lineInParagraphOffset,
        charOffsetInParagraph:
            charOffsetInParagraph ?? this.charOffsetInParagraph,
        charOffsetInChapter: charOffsetInChapter ?? this.charOffsetInChapter,
        bookPageProgress: bookPageProgress ?? this.bookPageProgress,
        chapterProgressRate: chapterProgressRate ?? this.chapterProgressRate,
        layoutFingerprint: layoutFingerprint ?? this.layoutFingerprint,
        bookType: bookType,
        genreType: genreType,
        updateState: updateState ?? this.updateState,
        msTimestamp: msTimestamp ?? this.msTimestamp,
        deviceId: deviceId,
      );
}

/// 章内进度。
class ChapterProgress {
  const ChapterProgress({
    required this.bookId,
    required this.chapterId,
    required this.chapterProgressRate,
    required this.isFinished,
    required this.updatedAt,
  });

  final String bookId;
  final String chapterId;
  final double chapterProgressRate;
  final bool isFinished;
  final int updatedAt;

  factory ChapterProgress.fromJson(Map<String, dynamic> json) => ChapterProgress(
        bookId: json['book_id'] as String,
        chapterId: json['chapter_id'] as String,
        chapterProgressRate:
            (json['chapter_progress_rate'] as num?)?.toDouble() ?? 0,
        isFinished: json['is_finished'] == true,
        updatedAt: (json['updated_at'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'book_id': bookId,
        'chapter_id': chapterId,
        'chapter_progress_rate': chapterProgressRate,
        'is_finished': isFinished,
        'updated_at': updatedAt,
      };
}

/// 搜索历史条目。
class SearchHistory {
  const SearchHistory({
    required this.keyword,
    required this.updateTime,
    required this.hitCount,
  });

  final String keyword;
  final int updateTime;
  final int hitCount;

  factory SearchHistory.fromJson(Map<String, dynamic> json) => SearchHistory(
        keyword: json['keyword'] as String,
        updateTime: (json['update_time'] as num?)?.toInt() ?? 0,
        hitCount: (json['hit_count'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'keyword': keyword,
        'update_time': updateTime,
        'hit_count': hitCount,
      };
}

/// 搜索结果。
class SearchResult {
  const SearchResult({
    required this.keyword,
    required this.books,
    required this.total,
  });

  final String keyword;
  final List<BookRef> books;
  final int total;
}

/// 搜索结果中的书籍引用（避免循环依赖）。
class BookRef {
  const BookRef({required this.bookId, required this.name});
  final String bookId;
  final String name;
}

/// 书签。
class Bookmark {
  const Bookmark({
    required this.id,
    required this.bookId,
    required this.chapterId,
    required this.chapterIndex,
    required this.chapterTitle,
    required this.paragraphIndex,
    required this.charOffsetInParagraph,
    required this.snippet,
    required this.createdAt,
  });

  final String id;
  final String bookId;
  final String chapterId;
  final int chapterIndex;
  final String chapterTitle;
  final int paragraphIndex;
  final int charOffsetInParagraph;
  final String snippet;
  final int createdAt;

  factory Bookmark.fromJson(Map<String, dynamic> json) => Bookmark(
        id: json['id'] as String,
        bookId: json['book_id'] as String,
        chapterId: json['chapter_id'] as String,
        chapterIndex: (json['chapter_index'] as num?)?.toInt() ?? 0,
        chapterTitle: json['chapter_title'] as String? ?? '',
        paragraphIndex: (json['paragraph_index'] as num?)?.toInt() ?? 0,
        charOffsetInParagraph:
            (json['char_offset_in_paragraph'] as num?)?.toInt() ?? 0,
        snippet: json['snippet'] as String? ?? '',
        createdAt: (json['created_at'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'book_id': bookId,
        'chapter_id': chapterId,
        'chapter_index': chapterIndex,
        'chapter_title': chapterTitle,
        'paragraph_index': paragraphIndex,
        'char_offset_in_paragraph': charOffsetInParagraph,
        'snippet': snippet,
        'created_at': createdAt,
      };
}

/// 划线/笔记。
class Highlight {
  const Highlight({
    required this.id,
    required this.bookId,
    required this.chapterId,
    required this.chapterIndex,
    required this.chapterTitle,
    required this.paragraphIndex,
    required this.startOffset,
    required this.endOffset,
    required this.text,
    required this.colorIndex,
    required this.note,
    required this.createdAt,
  });

  final String id;
  final String bookId;
  final String chapterId;
  final int chapterIndex;
  final String chapterTitle;
  final int paragraphIndex;
  final int startOffset;
  final int endOffset;
  final String text;
  final int colorIndex;
  final String note;
  final int createdAt;

  factory Highlight.fromJson(Map<String, dynamic> json) => Highlight(
        id: json['id'] as String,
        bookId: json['book_id'] as String,
        chapterId: json['chapter_id'] as String,
        chapterIndex: (json['chapter_index'] as num?)?.toInt() ?? 0,
        chapterTitle: json['chapter_title'] as String? ?? '',
        paragraphIndex: (json['paragraph_index'] as num?)?.toInt() ?? 0,
        startOffset: (json['start_offset'] as num?)?.toInt() ?? 0,
        endOffset: (json['end_offset'] as num?)?.toInt() ?? 0,
        text: json['text'] as String? ?? '',
        colorIndex: (json['color_index'] as num?)?.toInt() ?? 0,
        note: json['note'] as String? ?? '',
        createdAt: (json['created_at'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'book_id': bookId,
        'chapter_id': chapterId,
        'chapter_index': chapterIndex,
        'chapter_title': chapterTitle,
        'paragraph_index': paragraphIndex,
        'start_offset': startOffset,
        'end_offset': endOffset,
        'text': text,
        'color_index': colorIndex,
        'note': note,
        'created_at': createdAt,
      };

  Highlight copyWith({String? note}) => Highlight(
        id: id,
        bookId: bookId,
        chapterId: chapterId,
        chapterIndex: chapterIndex,
        chapterTitle: chapterTitle,
        paragraphIndex: paragraphIndex,
        startOffset: startOffset,
        endOffset: endOffset,
        text: text,
        colorIndex: colorIndex,
        note: note ?? this.note,
        createdAt: createdAt,
      );
}

/// 书评/评论。
class Review {
  const Review({
    required this.id,
    required this.bookId,
    required this.userName,
    required this.content,
    required this.score,
    required this.likeCount,
    required this.createdAt,
    this.isMine = false,
  });

  final String id;
  final String bookId;
  final String userName;
  final String content;
  final int score;
  final int likeCount;
  final int createdAt;
  final bool isMine;

  Review copyWithMine(bool value) => Review(
        id: id,
        bookId: bookId,
        userName: userName,
        content: content,
        score: score,
        likeCount: likeCount,
        createdAt: createdAt,
        isMine: value,
      );

  factory Review.fromJson(Map<String, dynamic> json) => Review(
        id: json['id'] as String,
        bookId: json['book_id'] as String,
        userName: json['user_name'] as String? ?? '',
        content: json['content'] as String? ?? '',
        score: (json['score'] as num?)?.toInt() ?? 0,
        likeCount: (json['like_count'] as num?)?.toInt() ?? 0,
        createdAt: (json['created_at'] as num?)?.toInt() ?? 0,
        isMine: json['is_mine'] == true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'book_id': bookId,
        'user_name': userName,
        'content': content,
        'score': score,
        'like_count': likeCount,
        'created_at': createdAt,
        'is_mine': isMine,
      };
}
