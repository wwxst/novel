import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';
import '../domain/models/book.dart';
import 'book_cover.dart';

/// 书籍列表项（书城/搜索/分类共用）。
class BookTile extends StatelessWidget {
  const BookTile({
    super.key,
    required this.book,
    required this.onTap,
    this.trailing,
    this.showAbstract = true,
    this.showTags = true,
  });

  final Book book;
  final VoidCallback onTap;
  final Widget? trailing;
  final bool showAbstract;
  final bool showTags;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.pageH2,
          vertical: AppTokens.space12,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BookCover.forBook(book),
            const SizedBox(width: AppTokens.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: AppTokens.fontSize16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppTokens.space4),
                  Text(
                    '${book.author} · ${book.category}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: AppTokens.fontSize12,
                      color: AppTokens.textSecondary,
                    ),
                  ),
                  if (showAbstract) ...[
                    const SizedBox(height: AppTokens.space4),
                    Text(
                      book.abstraction,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: AppTokens.fontSize12,
                        color: AppTokens.textSecondary,
                        height: 1.45,
                      ),
                    ),
                  ],
                  if (showTags) ...[
                    const SizedBox(height: AppTokens.space8),
                    Wrap(
                      spacing: AppTokens.space8,
                      children: [
                        _Tag(
                          text: book.isFinish ? '完结' : '连载',
                          color: book.isFinish
                              ? AppTokens.brandOrange
                              : AppTokens.textSecondary,
                        ),
                        _Tag(
                          text: '${book.score}分',
                          color: AppTokens.brandGold,
                        ),
                        _Tag(
                          text: '${(book.wordNumber / 10000).toStringAsFixed(1)}万字',
                          color: AppTokens.textSecondary,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: AppTokens.space8),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTokens.radiusBadge),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: AppTokens.fontSize10, color: color),
      ),
    );
  }
}
