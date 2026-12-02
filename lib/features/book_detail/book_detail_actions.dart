import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../bootstrap/providers.dart';
import '../../design/tokens.dart';
import '../../domain/models/book.dart';

/// 详情页底部操作栏：加入书架 / 开始阅读（显式按钮）。
class BookDetailActions extends ConsumerWidget {
  const BookDetailActions({super.key, required this.book});

  final Book book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inShelf = ref.watch(inShelfProvider(book.bookId)).value ?? false;
    final progress = ref.watch(progressProvider(book.bookId)).value;

    Future<void> toggleShelf() async {
      final repo = ref.read(appGraphProvider).shelf;
      if (inShelf) {
        await repo.remove(book.bookId);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('已移出书架')),
          );
        }
      } else {
        await repo.add(book);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('已加入书架')),
          );
        }
      }
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.pageH2,
        AppTokens.space8,
        AppTokens.pageH2,
        AppTokens.space8,
      ),
      decoration: const BoxDecoration(
        color: AppTokens.bgCard,
        border: Border(top: BorderSide(color: AppTokens.divider, width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: toggleShelf,
                child: Text(inShelf ? '已在书架' : '加入书架'),
              ),
            ),
            IconButton(
              tooltip: '下载管理',
              onPressed: () => context.push(
                '/downloads/${book.bookId}?name=${Uri.encodeComponent(book.name)}',
              ),
              icon: const Icon(Icons.download_outlined),
            ),
            const SizedBox(width: AppTokens.space4),
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: () {
                  final uri = progress == null
                      ? '/read/${book.bookId}'
                      : '/read/${book.bookId}?chapter=${progress.chapterId}';
                  context.push(uri);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppTokens.brandOrange,
                ),
                child: Text(progress == null ? '开始阅读' : '继续阅读'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
