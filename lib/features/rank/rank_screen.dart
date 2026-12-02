import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../bootstrap/providers.dart';
import '../../design/tokens.dart';
import '../../domain/models/book.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/state_views.dart';

/// 完整榜单页：tab 切换 + 排行列表 + 分页加载。
class RankScreen extends ConsumerStatefulWidget {
  const RankScreen({super.key, required this.tabId});

  final String tabId;

  @override
  ConsumerState<RankScreen> createState() => _RankScreenState();
}

class _RankScreenState extends ConsumerState<RankScreen> {
  late String _tabId = widget.tabId;

  @override
  Widget build(BuildContext context) {
    final tabs = ref.watch(rankTabsProvider);
    final rank = ref.watch(rankProvider(_tabId));
    return Scaffold(
      appBar: AppBar(title: const Text('榜单')),
      body: Column(
        children: [
          SizedBox(
            height: 40,
            child: tabs.when(
              loading: () => const SizedBox.shrink(),
              error: (e, _) => const SizedBox.shrink(),
              data: (items) => ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.pageH2,
                ),
                itemCount: items.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppTokens.space16),
                itemBuilder: (context, index) {
                  final tab = items[index];
                  final selected = tab.tabId == _tabId;
                  return GestureDetector(
                    onTap: () => setState(() => _tabId = tab.tabId),
                    child: Center(
                      child: Text(
                        tab.name,
                        style: TextStyle(
                          fontSize: AppTokens.fontSize15,
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.w400,
                          color: selected
                              ? AppTokens.textPrimary
                              : AppTokens.textSecondary,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          Expanded(
            child: rank.when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView(
                error: e,
                onRetry: () => ref.invalidate(rankProvider(_tabId)),
              ),
              data: (list) {
                final items = list.pages.expand((p) => p.items).toList();
                if (items.isEmpty) {
                  return const EmptyView(message: '榜单暂无数据');
                }
                return ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) =>
                      _RankRow(item: items[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({required this.item});

  final RankItem item;

  @override
  Widget build(BuildContext context) {
    final book = item.book;
    final rankColor = switch (item.rank) {
      1 => AppTokens.goldNumber1,
      2 => AppTokens.rankSilver,
      3 => AppTokens.rankBronze,
      _ => AppTokens.textTertiary,
    };
    return InkWell(
      onTap: book == null ? null : () => context.push('/book/${book.bookId}'),
      child: SizedBox(
        height: AppTokens.rankRowHeight + 44,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTokens.pageH2),
          child: Row(
            children: [
              SizedBox(
                width: 28,
                child: Text(
                  '${item.rank}',
                  style: TextStyle(
                    fontSize: AppTokens.fontSize18,
                    fontWeight: FontWeight.w600,
                    fontStyle: FontStyle.italic,
                    color: rankColor,
                  ),
                ),
              ),
              if (book != null) ...[
                BookCover.forBook(book, width: 48, height: 66),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        book.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: AppTokens.fontSize15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: AppTokens.space4),
                      Text(
                        book.abstraction,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: AppTokens.fontSize12,
                          color: AppTokens.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppTokens.space4),
                      Row(
                        children: [
                          Text(
                            item.heat,
                            style: const TextStyle(
                              fontSize: AppTokens.fontSize10,
                              color: AppTokens.badgeHot,
                            ),
                          ),
                          const SizedBox(width: AppTokens.space8),
                          Text(
                            item.reviewTag,
                            style: const TextStyle(
                              fontSize: AppTokens.fontSize10,
                              color: AppTokens.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ] else
                Expanded(child: Text('书籍信息缺失（${item.bookId}）')),
            ],
          ),
        ),
      ),
    );
  }
}
