/// 书籍与分类领域模型（纯 Dart）。
library;

class Book {
  const Book({
    required this.bookId,
    required this.name,
    required this.author,
    required this.authorId,
    required this.abstraction,
    required this.category,
    required this.tags,
    required this.serialCount,
    required this.lastSerialCount,
    required this.isFinish,
    required this.wordNumber,
    required this.score,
    required this.readCount,
    required this.coverUrl,
    required this.smallCoverUrl,
    required this.colorDominate,
    required this.lastChapterTitle,
    required this.lastChapterUpdateTime,
    required this.platform,
    required this.source,
    required this.isEbook,
    required this.updatedAt,
  });

  final String bookId;
  final String name;
  final String author;
  final String authorId;
  final String abstraction;
  final String category;
  final List<String> tags;
  final int serialCount;
  final int lastSerialCount;
  final bool isFinish;
  final int wordNumber;
  final String score;
  final int readCount;
  final String coverUrl;
  final String smallCoverUrl;
  final String colorDominate;
  final String lastChapterTitle;
  final int lastChapterUpdateTime;
  final String platform;
  final String source;
  final bool isEbook;
  final int updatedAt;

  /// 用于占位封面的主色（十六进制字符串）。
  String get coverColorHex => colorDominate;

  factory Book.fromJson(Map<String, dynamic> json) => Book(
        bookId: json['book_id'] as String,
        name: json['name'] as String? ?? '',
        author: json['author'] as String? ?? '',
        authorId: json['author_id'] as String? ?? '',
        abstraction: json['abstraction'] as String? ?? '',
        category: json['category'] as String? ?? '',
        tags: ((json['tags'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(growable: false),
        serialCount: (json['serial_count'] as num?)?.toInt() ?? 0,
        lastSerialCount: (json['last_serial_count'] as num?)?.toInt() ?? 0,
        isFinish: (json['is_finish'] as num?)?.toInt() == 1,
        wordNumber: (json['word_number'] as num?)?.toInt() ?? 0,
        score: json['score']?.toString() ?? '',
        readCount: (json['read_count'] as num?)?.toInt() ?? 0,
        coverUrl: json['cover_url'] as String? ?? '',
        smallCoverUrl: json['small_cover_url'] as String? ?? '',
        colorDominate: json['color_dominate'] as String? ?? '#999999',
        lastChapterTitle: json['last_chapter_title'] as String? ?? '',
        lastChapterUpdateTime:
            (json['last_chapter_update_time'] as num?)?.toInt() ?? 0,
        platform: json['platform'] as String? ?? '',
        source: json['source'] as String? ?? '',
        isEbook: (json['is_ebook'] as num?)?.toInt() == 1,
        updatedAt: (json['updated_at'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'book_id': bookId,
        'name': name,
        'author': author,
        'author_id': authorId,
        'abstraction': abstraction,
        'category': category,
        'tags': tags,
        'serial_count': serialCount,
        'last_serial_count': lastSerialCount,
        'is_finish': isFinish ? 1 : 0,
        'word_number': wordNumber,
        'score': score,
        'read_count': readCount,
        'cover_url': coverUrl,
        'small_cover_url': smallCoverUrl,
        'color_dominate': colorDominate,
        'last_chapter_title': lastChapterTitle,
        'last_chapter_update_time': lastChapterUpdateTime,
        'platform': platform,
        'source': source,
        'is_ebook': isEbook ? 1 : 0,
        'updated_at': updatedAt,
      };

  Book copyWith({
    String? name,
    String? abstraction,
    String? category,
    List<String>? tags,
    int? serialCount,
    int? lastSerialCount,
    bool? isFinish,
    int? wordNumber,
    String? score,
    int? readCount,
    String? colorDominate,
    String? lastChapterTitle,
    int? lastChapterUpdateTime,
  }) =>
      Book(
        bookId: bookId,
        name: name ?? this.name,
        author: author,
        authorId: authorId,
        abstraction: abstraction ?? this.abstraction,
        category: category ?? this.category,
        tags: tags ?? this.tags,
        serialCount: serialCount ?? this.serialCount,
        lastSerialCount: lastSerialCount ?? this.lastSerialCount,
        isFinish: isFinish ?? this.isFinish,
        wordNumber: wordNumber ?? this.wordNumber,
        score: score ?? this.score,
        readCount: readCount ?? this.readCount,
        coverUrl: coverUrl,
        smallCoverUrl: smallCoverUrl,
        colorDominate: colorDominate ?? this.colorDominate,
        lastChapterTitle: lastChapterTitle ?? this.lastChapterTitle,
        lastChapterUpdateTime:
            lastChapterUpdateTime ?? this.lastChapterUpdateTime,
        platform: platform,
        source: source,
        isEbook: isEbook,
        updatedAt: updatedAt,
      );

  @override
  bool operator ==(Object other) =>
      other is Book && other.bookId == bookId && other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(bookId, updatedAt);
}

class CategorySchema {
  const CategorySchema({
    required this.categoryId,
    required this.name,
    required this.routeSchema,
  });

  final int categoryId;
  final String name;
  final String routeSchema;

  factory CategorySchema.fromJson(Map<String, dynamic> json) => CategorySchema(
        categoryId: (json['category_id'] as num?)?.toInt() ?? 0,
        name: json['name'] as String? ?? '',
        routeSchema: json['schema'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'category_id': categoryId,
        'name': name,
        'schema': routeSchema,
      };
}

class BookDetail {
  const BookDetail({
    required this.book,
    required this.categorySchema,
    required this.catalogSummary,
  });

  final Book book;
  final List<CategorySchema> categorySchema;
  final CatalogSummary catalogSummary;

  factory BookDetail.fromJson(Map<String, dynamic> json) => BookDetail(
        book: Book.fromJson(json['book'] as Map<String, dynamic>),
        categorySchema: ((json['category_schema'] as List?) ?? const [])
            .map((e) => CategorySchema.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
        catalogSummary: CatalogSummary.fromJson(
          (json['catalog_summary'] as Map<String, dynamic>?) ?? const {},
        ),
      );
}

class CatalogSummary {
  const CatalogSummary({required this.totalChapters, required this.isFinish});

  final int totalChapters;
  final bool isFinish;

  factory CatalogSummary.fromJson(Map<String, dynamic> json) => CatalogSummary(
        totalChapters: (json['total_chapters'] as num?)?.toInt() ?? 0,
        isFinish: json['is_finish'] == true ||
            (json['is_finish'] as num?)?.toInt() == 1,
      );
}

/// 书城信息流类型。
enum FeedKind { recommend, novel, finish, rank, category }

/// 榜单条目。
class RankItem {
  const RankItem({
    required this.rank,
    required this.bookId,
    required this.heat,
    required this.reviewTag,
    required this.score,
    required this.historyTag,
    this.book,
  });

  final int rank;
  final String bookId;
  final String heat;
  final String reviewTag;
  final String score;
  final String historyTag;
  final Book? book;

  factory RankItem.fromJson(Map<String, dynamic> json) => RankItem(
        rank: (json['rank'] as num?)?.toInt() ?? 0,
        bookId: json['book_id'] as String? ?? '',
        heat: json['heat'] as String? ?? '',
        reviewTag: json['review_tag'] as String? ?? '',
        score: json['score'] as String? ?? '',
        historyTag: json['history_tag'] as String? ?? '',
        book: json['book'] == null
            ? null
            : Book.fromJson(json['book'] as Map<String, dynamic>),
      );

  RankItem withBook(Book book) => RankItem(
        rank: rank,
        bookId: bookId,
        heat: heat,
        reviewTag: reviewTag,
        score: score,
        historyTag: historyTag,
        book: book,
      );
}

class RankPage {
  const RankPage({required this.page, required this.items});

  final int page;
  final List<RankItem> items;

  factory RankPage.fromJson(Map<String, dynamic> json) => RankPage(
        page: (json['page'] as num?)?.toInt() ?? 0,
        items: ((json['items'] as List?) ?? const [])
            .map((e) => RankItem.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
      );
}

class RankList {
  const RankList({
    required this.tabId,
    required this.pageSize,
    required this.pages,
  });

  final String tabId;
  final int pageSize;
  final List<RankPage> pages;

  factory RankList.fromJson(Map<String, dynamic> json) => RankList(
        tabId: json['tab_id'] as String? ?? '',
        pageSize: (json['page_size'] as num?)?.toInt() ?? 8,
        pages: ((json['pages'] as List?) ?? const [])
            .map((e) => RankPage.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
      );
}

class RankTab {
  const RankTab({required this.tabId, required this.name});

  final String tabId;
  final String name;

  factory RankTab.fromJson(Map<String, dynamic> json) => RankTab(
        tabId: json['tab_id'] as String? ?? '',
        name: json['name'] as String? ?? '',
      );
}
