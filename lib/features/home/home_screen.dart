import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../bootstrap/providers.dart';
import '../../design/tokens.dart';
import '../../domain/models/book.dart';
import '../../widgets/book_tile.dart';
import '../../widgets/state_views.dart';

/// 书城首页：搜索入口 + 频道切换 + 推荐流 + 榜单入口。
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _channel = 0;

  static const List<({String label, FeedKind kind})> _channels = [
    (label: '推荐', kind: FeedKind.recommend),
    (label: '小说', kind: FeedKind.novel),
    (label: '完本', kind: FeedKind.finish),
  ];

  @override
  Widget build(BuildContext context) {
    final kind = _channels[_channel].kind;
    final feed = ref.watch(feedProvider(kind));
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _SearchBar(onTap: () => context.push('/search')),
            SizedBox(
              height: AppTokens.channelTabRowHeight,
              child: Row(
                children: [
                  const SizedBox(width: AppTokens.pageH2),
                  for (var i = 0; i < _channels.length; i++)
                    _ChannelTab(
                      label: _channels[i].label,
                      selected: i == _channel,
                      onTap: () => setState(() => _channel = i),
                    ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => context.push('/rank/recommend'),
                    child: const Text(
                      '榜单 ›',
                      style: TextStyle(fontSize: AppTokens.fontSize12),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.read(appGraphProvider).books.invalidate();
                  ref.invalidate(feedProvider(kind));
                  await ref.read(feedProvider(kind).future);
                },
                child: feed.when(
                  loading: () => const LoadingView(message: '正在加载书城'),
                  error: (e, _) => ErrorView(
                    error: e,
                    onRetry: () => ref.invalidate(feedProvider(kind)),
                  ),
                  data: (books) {
                    if (books.isEmpty) {
                      return const EmptyView(
                        message: '暂时没有内容',
                        icon: Icons.menu_book_outlined,
                      );
                    }
                    return ListView.builder(
                      itemCount: books.length,
                      itemBuilder: (context, index) {
                        final book = books[index];
                        return BookTile(
                          book: book,
                          onTap: () => context.push('/book/${book.bookId}'),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.pageH2,
        AppTokens.space8,
        AppTokens.pageH2,
        AppTokens.space4,
      ),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: AppTokens.space12),
          decoration: BoxDecoration(
            color: AppTokens.searchPillBg,
            borderRadius: BorderRadius.circular(AppTokens.radiusPill),
          ),
          child: const Row(
            children: [
              Icon(Icons.search, size: 18, color: AppTokens.textSecondary),
              SizedBox(width: AppTokens.space8),
              Text(
                '搜索书名 / 作者 / 分类',
                style: TextStyle(
                  color: AppTokens.textTertiary,
                  fontSize: AppTokens.fontSize14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChannelTab extends StatelessWidget {
  const _ChannelTab({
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
                fontSize: AppTokens.fontSize16,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected ? AppTokens.textPrimary : AppTokens.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              width: 20,
              height: 2,
              decoration: BoxDecoration(
                color: selected ? AppTokens.brandOrange : Colors.transparent,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
