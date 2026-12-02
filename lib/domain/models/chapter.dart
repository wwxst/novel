/// 章节内容模型（纯 Dart，无 Flutter 依赖）。
///
/// 正文块只允许 4 种类型：标题 / 段落 / 引言 / 图片。
/// 数据来源是仓库内自写 Mock JSON，字段名保持 snake_case 以兼容既有数据契约。
library;

enum BlockKind { title, paragraph, quote, image }

/// 正文块。`text` 对图片块为空，改用 [src]/[alt]。
class ContentBlock {
  const ContentBlock({
    required this.kind,
    this.text = '',
    this.src = '',
    this.alt = '',
  });

  final BlockKind kind;
  final String text;
  final String src;
  final String alt;

  int get textLength => text.length;

  factory ContentBlock.fromJson(Map<String, dynamic> json) {
    switch (json['type'] as String? ?? 'paragraph') {
      case 'title':
        return ContentBlock(kind: BlockKind.title, text: json['text'] as String? ?? '');
      case 'quote':
        return ContentBlock(kind: BlockKind.quote, text: json['text'] as String? ?? '');
      case 'image':
        return ContentBlock(
          kind: BlockKind.image,
          src: json['src'] as String? ?? '',
          alt: json['alt'] as String? ?? '',
        );
      default:
        return ContentBlock(kind: BlockKind.paragraph, text: json['text'] as String? ?? '');
    }
  }

  Map<String, dynamic> toJson() => switch (kind) {
        BlockKind.image => {'type': 'image', 'src': src, 'alt': alt},
        BlockKind.title => {'type': 'title', 'text': text},
        BlockKind.quote => {'type': 'quote', 'text': text},
        BlockKind.paragraph => {'type': 'paragraph', 'text': text},
      };
}

/// 一章正文。
class ChapterContent {
  const ChapterContent({
    required this.chapterId,
    required this.bookId,
    required this.chapterIndex,
    required this.title,
    required this.blocks,
  });

  final String chapterId;
  final String bookId;
  final int chapterIndex;
  final String title;
  final List<ContentBlock> blocks;

  factory ChapterContent.fromJson(Map<String, dynamic> json) => ChapterContent(
        chapterId: json['chapter_id'] as String,
        bookId: json['book_id'] as String,
        chapterIndex: (json['chapter_index'] as num?)?.toInt() ?? 0,
        title: json['title'] as String? ?? '',
        blocks: ((json['blocks'] as List?) ?? const [])
            .map((e) => ContentBlock.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
        'chapter_id': chapterId,
        'book_id': bookId,
        'chapter_index': chapterIndex,
        'title': title,
        'blocks': blocks.map((b) => b.toJson()).toList(),
      };

  /// 安全取块。
  ContentBlock? contentBlocksSafe(int index) =>
      index >= 0 && index < blocks.length ? blocks[index] : null;

  /// 章节纯文本（用于 TTS / 复制 / 搜索）。
  String get plainText => blocks
      .where((b) => b.kind != BlockKind.image)
      .map((b) => b.text)
      .join('\n');
}

/// 目录中的一章元信息（不含正文）。
class ChapterMeta {
  const ChapterMeta({
    required this.chapterId,
    required this.chapterIndex,
    required this.title,
    required this.wordCount,
    required this.updateTime,
  });

  final String chapterId;
  final int chapterIndex;
  final String title;
  final int wordCount;
  final int updateTime;

  factory ChapterMeta.fromJson(Map<String, dynamic> json) => ChapterMeta(
        chapterId: json['chapter_id'] as String,
        chapterIndex: (json['chapter_index'] as num?)?.toInt() ?? 0,
        title: json['title'] as String? ?? '',
        wordCount: (json['word_count'] as num?)?.toInt() ?? 0,
        updateTime: (json['update_time'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'chapter_id': chapterId,
        'chapter_index': chapterIndex,
        'title': title,
        'word_count': wordCount,
        'update_time': updateTime,
      };
}

/// 整本书目录。
class Catalog {
  const Catalog({
    required this.bookId,
    required this.totalChapters,
    required this.chapters,
  });

  final String bookId;
  final int totalChapters;
  final List<ChapterMeta> chapters;

  factory Catalog.fromJson(Map<String, dynamic> json) => Catalog(
        bookId: json['book_id'] as String,
        totalChapters: (json['total_chapters'] as num?)?.toInt() ?? 0,
        chapters: ((json['chapters'] as List?) ?? const [])
            .map((e) => ChapterMeta.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
        'book_id': bookId,
        'total_chapters': totalChapters,
        'chapters': chapters.map((c) => c.toJson()).toList(),
      };

  ChapterMeta? chapterAt(int index) =>
      index >= 0 && index < chapters.length ? chapters[index] : null;

  int indexOfChapterId(String chapterId) =>
      chapters.indexWhere((c) => c.chapterId == chapterId);
}
