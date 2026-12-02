import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../bootstrap/providers.dart';
import '../../design/tokens.dart';
import '../../widgets/state_views.dart';

/// 阅读历史页：列表、删除单条、清空。
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyStreamProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('阅读历史'),
        actions: [
          TextButton(
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('清空阅读历史？'),
                  content: const Text('此操作不可撤销，阅读进度不受影响。'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('取消'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: const Text('清空'),
                    ),
                  ],
                ),
              );
              if (confirmed == true) {
                await ref.read(appGraphProvider).shelf.clearHistory();
              }
            },
            child: const Text('清空'),
          ),
        ],
      ),
      body: history.when(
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
          return ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, _) => const Divider(height: 0.5),
            itemBuilder: (context, index) {
              final item = items[index];
              return ListTile(
                title: Text(
                  item.bookName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '读到 ${item.resource}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: AppTokens.fontSize12),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => ref
                      .read(appGraphProvider)
                      .shelf
                      .removeHistory(item.bookId),
                ),
                onTap: () => context.push('/book/${item.bookId}'),
              );
            },
          );
        },
      ),
    );
  }
}
