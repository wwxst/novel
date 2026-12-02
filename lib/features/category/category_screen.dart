import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../bootstrap/providers.dart';
import '../../design/tokens.dart';
import '../../domain/models/book.dart';
import '../../widgets/book_tile.dart';
import '../../widgets/state_views.dart';

/// 分类页：分类列表 + 分类下的书单（由书籍 tag/category 聚合）。
class CategoryScreen extends ConsumerStatefulWidget {
  const CategoryScreen({super.key});

  @override
  ConsumerState<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends ConsumerState<CategoryScreen> {
  String? _selected;

  @override
  Widget build(BuildContext context) {
    final feed = ref.watch(feedProvider(FeedKind.category));
    return Scaffold(
      appBar: AppBar(title: const Text('分类')),
      body: feed.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          error: e,
          onRetry: () => ref.invalidate(feedProvider(FeedKind.category)),
        ),
        data: (books) {
          if (books.isEmpty) {
            return const EmptyView(message: '暂无分类数据');
          }
          final categories = _categoriesOf(books);
          final filtered = _selected == null
              ? books
              : books.where((b) => _matches(b, _selected!)).toList();
          return Column(
            children: [
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.pageH2,
                  ),
                  itemCount: categories.length + 1,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppTokens.space8),
                  itemBuilder: (context, index) {
                    final label = index == 0 ? '全部' : categories[index - 1];
                    final selected =
                        (index == 0 && _selected == null) || _selected == label;
                    return GestureDetector(
                      onTap: () => setState(
                        () => _selected = index == 0 ? null : label,
                      ),
                      child: Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: AppTokens.fontSize14,
                            color: selected
                                ? AppTokens.brandOrange
                                : AppTokens.textSecondary,
                            fontWeight:
                                selected ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const Divider(height: 0.5),
              Expanded(
                child: filtered.isEmpty
                    ? const EmptyView(message: '该分类下暂无书籍')
                    : ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final book = filtered[index];
                          return BookTile(
                            book: book,
                            showTags: false,
                            onTap: () => context.push('/book/${book.bookId}'),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<String> _categoriesOf(List<Book> books) {
    final set = <String>{};
    for (final book in books) {
      for (final part in book.category.split('·')) {
        if (part.trim().isNotEmpty) set.add(part.trim());
      }
      set.addAll(book.tags.take(2));
    }
    return set.toList()..sort();
  }

  bool _matches(Book book, String category) =>
      book.category.contains(category) || book.tags.contains(category);
}
