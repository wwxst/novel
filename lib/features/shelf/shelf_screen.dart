import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../bootstrap/providers.dart';
import '../../design/tokens.dart';
import '../../domain/models/library.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/state_views.dart';

/// 书架：书籍 / 收藏 / 最近阅读 三个子 tab，支持置顶、星标与删除。
class ShelfScreen extends ConsumerStatefulWidget {
  const ShelfScreen({super.key});

  @override
  ConsumerState<ShelfScreen> createState() => _ShelfScreenState();
}

class _ShelfScreenState extends ConsumerState<ShelfScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('书架'),
        actions: [
          IconButton(
            tooltip: '阅读历史',
            onPressed: () => context.push('/history'),
            icon: const Icon(Icons.history),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 44,
            child: Row(
              children: [
                const SizedBox(width: AppTokens.pageH2),
                _TabButton(
                  label: '书籍',
                  selected: _tab == 0,
                  onTap: () => setState(() => _tab = 0),
                ),
                _TabButton(
                  label: '收藏',
                  selected: _tab == 1,
                  onTap: () => setState(() => _tab = 1),
                ),
                _TabButton(
                  label: '最近阅读',
                  selected: _tab == 2,
                  onTap: () => setState(() => _tab = 2),
                ),
              ],
            ),
          ),
          Expanded(
            child: switch (_tab) {
              0 => const _ShelfGrid(),
              1 => const _ShelfGrid(onlyFavorites: true),
              _ => const _RecentList(),
            },
          ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.space12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: AppTokens.fontSize15,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected ? AppTokens.textPrimary : AppTokens.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              width: 18,
              height: 2,
              color: selected ? AppTokens.brandOrange : Colors.transparent,
            ),
          ],
        ),
      ),
    );
  }
}

class _ShelfGrid extends ConsumerWidget {
  const _ShelfGrid({this.onlyFavorites = false});

  final bool onlyFavorites;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shelf = ref.watch(shelfStreamProvider);
    return shelf.when(
      loading: () => const LoadingView(),
      error: (e, _) => ErrorView(
        error: e,
        onRetry: () => ref.invalidate(shelfStreamProvider),
      ),
      data: (allItems) {
        final items = onlyFavorites
            ? allItems.where((i) => i.isAsterisked).toList()
            : allItems;
        if (items.isEmpty) {
          return EmptyView(
            message: onlyFavorites
                ? '还没有收藏的书籍，长按书架封面可加星标'
                : '书架还是空的',
            icon: onlyFavorites ? Icons.star_border : Icons.bookmarks_outlined,
            actionLabel: onlyFavorites ? null : '去书城逛逛',
            onAction: onlyFavorites ? null : () => context.go('/home'),
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.all(AppTokens.pageH2),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            childAspectRatio: 0.62,
            crossAxisSpacing: AppTokens.space12,
            mainAxisSpacing: AppTokens.space16,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) => _ShelfCard(item: items[index]),
        );
      },
    );
  }
}

class _ShelfCard extends ConsumerWidget {
  const _ShelfCard({required this.item});

  final BookshelfItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 进度以库中的实时记录为准；书架冗余字段可能是加入书架时的旧快照。
    final progress = ref.watch(progressProvider(item.bookId)).value;
    final subtitle = progress != null
        ? '读到 第${progress.chapterIndex + 1}章 · '
            '${(progress.chapterProgressRate * 100).toStringAsFixed(0)}%'
        : (item.lastReadChapterTitle.isEmpty
            ? '未读'
            : '读到 ${item.lastReadChapterTitle}');
    return GestureDetector(
      onTap: () => context.push('/book/${item.bookId}'),
      onLongPress: () => _showActions(context, ref),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                BookCover(
                  name: item.bookName,
                  colorHex: item.colorDominate,
                  width: double.infinity,
                  height: double.infinity,
                ),
                if (item.isPinned)
                  const Positioned(
                    top: 4,
                    right: 4,
                    child: Icon(Icons.push_pin, size: 14, color: Colors.white),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            item.bookName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: AppTokens.fontSize12,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: AppTokens.fontSize10,
              color: AppTokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showActions(BuildContext context, WidgetRef ref) async {
    final repo = ref.read(appGraphProvider).shelf;
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.push_pin_outlined),
              title: Text(item.isPinned ? '取消置顶' : '置顶'),
              onTap: () async {
                await repo.setPinned(item.bookId, !item.isPinned);
                if (sheetContext.mounted) Navigator.pop(sheetContext);
              },
            ),
            ListTile(
              leading: const Icon(Icons.star_border),
              title: Text(item.isAsterisked ? '取消星标' : '星标'),
              onTap: () async {
                await repo.setAsterisked(item.bookId, !item.isAsterisked);
                if (sheetContext.mounted) Navigator.pop(sheetContext);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('移出书架'),
              onTap: () async {
                await repo.remove(item.bookId);
                if (sheetContext.mounted) Navigator.pop(sheetContext);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentList extends ConsumerWidget {
  const _RecentList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyStreamProvider);
    return history.when(
      loading: () => const LoadingView(),
      error: (e, _) => ErrorView(
        error: e,
        onRetry: () => ref.invalidate(historyStreamProvider),
      ),
      data: (items) {
        if (items.isEmpty) {
          return const EmptyView(
            message: '还没有阅读记录',
            icon: Icons.history,
          );
        }
        return ListView.builder(
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            return ListTile(
              leading: Container(
                width: 40,
                height: 54,
                decoration: BoxDecoration(
                  color: _parseColor(item.colorDominate),
                  borderRadius: BorderRadius.circular(AppTokens.radiusCover),
                ),
              ),
              title: Text(item.bookName, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(
                '读到 ${item.resource}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: AppTokens.fontSize11),
              ),
              trailing: Text(
                _formatTime(item.readTime),
                style: const TextStyle(
                  fontSize: AppTokens.fontSize11,
                  color: AppTokens.textTertiary,
                ),
              ),
              onTap: () => context.push('/book/${item.bookId}'),
            );
          },
        );
      },
    );
  }

  static Color _parseColor(String hex) {
    var value = hex.replaceFirst('#', '');
    if (value.length == 6) value = 'FF$value';
    return Color(int.tryParse(value, radix: 16) ?? 0xFF999999);
  }

  static String _formatTime(int ms) {
    if (ms == 0) return '';
    final date = DateTime.fromMillisecondsSinceEpoch(ms);
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 1) return '刚刚';
    if (diff.inHours < 1) return '${diff.inMinutes}分钟前';
    if (diff.inDays < 1) return '${diff.inHours}小时前';
    if (diff.inDays < 30) return '${diff.inDays}天前';
    return '${date.month}-${date.day}';
  }
}
