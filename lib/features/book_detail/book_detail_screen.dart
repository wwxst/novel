import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../bootstrap/providers.dart';
import '../../design/tokens.dart';
import '../../domain/models/book.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/state_views.dart';
import 'book_detail_actions.dart';
import 'book_reviews_section.dart';

/// 书籍详情页（独立页面，可深链分享）。
class BookDetailScreen extends ConsumerWidget {
  const BookDetailScreen({super.key, required this.bookId});

  final String bookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(bookDetailProvider(bookId));
    return Scaffold(
      appBar: AppBar(
        title: const Text('书籍详情'),
        actions: [
          IconButton(
            tooltip: '书签与笔记',
            onPressed: () => context.push('/annotations/$bookId'),
            icon: const Icon(Icons.bookmark_border),
          ),
        ],
      ),
      body: detail.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          error: e,
          onRetry: () => ref.invalidate(bookDetailProvider(bookId)),
        ),
        data: (data) => _DetailBody(detail: data),
      ),
    );
  }
}

class _DetailBody extends ConsumerWidget {
  const _DetailBody({required this.detail});

  final BookDetail detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final book = detail.book;
    final catalog = ref.watch(catalogProvider(book.bookId));
    final progress = ref.watch(progressProvider(book.bookId));

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
        Padding(
          padding: const EdgeInsets.all(AppTokens.pageH2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCover.forBook(book, width: 96, height: 128),
              const SizedBox(width: AppTokens.space16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.name,
                      style: const TextStyle(
                        fontSize: AppTokens.fontSize20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppTokens.space4),
                    Text(
                      book.author,
                      style: const TextStyle(
                        fontSize: AppTokens.fontSize12,
                        color: AppTokens.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppTokens.space8),
                    Row(
                      children: [
                        Text(
                          book.score,
                          style: const TextStyle(
                            fontSize: AppTokens.fontSize18,
                            fontWeight: FontWeight.w600,
                            color: AppTokens.brandGold,
                          ),
                        ),
                        const SizedBox(width: AppTokens.space12),
                        Text(
                          '${(book.wordNumber / 10000).toStringAsFixed(1)}万字 · '
                          '${book.isFinish ? '完结' : '连载'}',
                          style: const TextStyle(
                            fontSize: AppTokens.fontSize12,
                            color: AppTokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTokens.space12),
                    Wrap(
                      spacing: AppTokens.space8,
                      runSpacing: AppTokens.space4,
                      children: [
                        for (final tag in book.tags.take(5))
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppTokens.searchPillBg,
                              borderRadius: BorderRadius.circular(
                                AppTokens.radiusBadge,
                              ),
                            ),
                            child: Text(
                              tag,
                              style: const TextStyle(
                                fontSize: AppTokens.fontSize11,
                                color: AppTokens.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 0.5),
        Padding(
          padding: const EdgeInsets.all(AppTokens.pageH2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '简介',
                style: TextStyle(
                  fontSize: AppTokens.fontSize16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppTokens.space8),
              Text(
                book.abstraction,
                style: const TextStyle(
                  fontSize: AppTokens.fontSize14,
                  color: AppTokens.textSecondary,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 0.5),
        Padding(
          padding: const EdgeInsets.all(AppTokens.pageH2),
          child: Row(
            children: [
              const Text(
                '目录',
                style: TextStyle(
                  fontSize: AppTokens.fontSize16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              catalog.when(
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
                data: (c) => Text(
                  '共 ${c.totalChapters} 章',
                  style: const TextStyle(
                    fontSize: AppTokens.fontSize12,
                    color: AppTokens.textSecondary,
                  ),
                ),
              ),
              const Spacer(),
              if (progress.value != null)
                Text(
                  '读到 第${(progress.value!.chapterIndex + 1)}章',
                  style: const TextStyle(
                    fontSize: AppTokens.fontSize12,
                    color: AppTokens.brandOrange,
                  ),
                ),
            ],
          ),
        ),
        catalog.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(AppTokens.space16),
            child: LoadingView(),
          ),
          error: (e, _) => ErrorView(
            error: e,
            onRetry: () => ref.invalidate(catalogProvider(book.bookId)),
          ),
          data: (c) => Column(
            children: [
              for (final chapter in c.chapters.take(10))
                ListTile(
                  dense: true,
                  title: Text(
                    chapter.title,
                    style: const TextStyle(fontSize: AppTokens.fontSize14),
                  ),
                  trailing: Text(
                    '${chapter.wordCount}字',
                    style: const TextStyle(
                      fontSize: AppTokens.fontSize11,
                      color: AppTokens.textTertiary,
                    ),
                  ),
                  onTap: () => _openReader(context, book, chapter.chapterId),
                ),
              if (c.chapters.length > 10)
                TextButton(
                  onPressed: () => _openReader(context, book, null),
                  child: Text('查看全部 ${c.totalChapters} 章'),
                ),
            ],
          ),
        ),
        const Divider(height: 0.5),
        BookReviewsSection(bookId: book.bookId),
          ],
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: BookDetailActions(book: book),
        ),
      ],
    );
  }

  void _openReader(BuildContext context, Book book, String? chapterId) {
    final uri = chapterId == null
        ? '/read/${book.bookId}'
        : '/read/${book.bookId}?chapter=$chapterId';
    context.push(uri);
  }
}
