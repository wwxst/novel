import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../bootstrap/providers.dart';
import '../../design/tokens.dart';
import '../../domain/models/library.dart';
import '../../widgets/state_views.dart';

/// 详情页书评区：列表 + 写书评。
///
/// 数据源为自有服务端时读/写后端；未登录或离线时落本地并明确提示，
/// 不显示"已同步"之类的虚假状态。
class BookReviewsSection extends ConsumerWidget {
  const BookReviewsSection({super.key, required this.bookId});

  final String bookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviews = ref.watch(reviewsProvider(bookId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppTokens.pageH2,
            AppTokens.space16,
            AppTokens.pageH2,
            AppTokens.space8,
          ),
          child: Row(
            children: [
              const Text(
                '书评',
                style: TextStyle(
                  fontSize: AppTokens.fontSize16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              reviews.when(
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
                data: (items) => Text(
                  '${items.length} 条',
                  style: const TextStyle(
                    fontSize: AppTokens.fontSize12,
                    color: AppTokens.textSecondary,
                  ),
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => _compose(context, ref),
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('写书评'),
              ),
            ],
          ),
        ),
        reviews.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: AppTokens.space16),
            child: LoadingView(),
          ),
          error: (e, _) => Padding(
            padding: const EdgeInsets.all(AppTokens.pageH2),
            child: ErrorView(
              error: e,
              onRetry: () => ref.invalidate(reviewsProvider(bookId)),
            ),
          ),
          data: (items) {
            if (items.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppTokens.pageH2,
                  vertical: AppTokens.space16,
                ),
                child: Text(
                  '还没有书评，来写第一条吧',
                  style: TextStyle(
                    fontSize: AppTokens.fontSize14,
                    color: AppTokens.textTertiary,
                  ),
                ),
              );
            }
            return Column(
              children: [
                for (final review in items.take(5))
                  _ReviewRow(bookId: bookId, review: review),
                if (items.length > 5)
                  Text(
                    '仅显示最新 5 条，共 ${items.length} 条',
                    style: const TextStyle(
                      fontSize: AppTokens.fontSize11,
                      color: AppTokens.textTertiary,
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Future<void> _compose(BuildContext context, WidgetRef ref) async {
    // 对话框自身持有 TextEditingController，随路由一起销毁；
    // 在 showDialog 返回后立即 dispose 会在退场动画期间触发框架断言。
    final draft = await showDialog<({String text, int score})>(
      context: context,
      builder: (_) => const _ReviewDialog(),
    );
    if (draft == null || draft.text.isEmpty || !context.mounted) return;

    final app = ref.read(appSettingsProvider);
    try {
      final result = await ref.read(appGraphProvider).reviews.addReview(
            bookId: bookId,
            userName: app.nickname,
            content: draft.text,
            score: draft.score,
          );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.remote
                ? '书评已发布'
                : '书评已保存在本机（登录并配置服务端后会同步）',
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('发布失败：$e')),
      );
    }
  }
}

/// 写书评对话框：评分 + 正文。控制器归本 State 所有，销毁时释放。
class _ReviewDialog extends StatefulWidget {
  const _ReviewDialog();

  @override
  State<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<_ReviewDialog> {
  final TextEditingController _controller = TextEditingController();
  int _score = 5;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('写书评'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  onPressed: () => setState(() => _score = i),
                  icon: Icon(
                    i <= _score ? Icons.star : Icons.star_border,
                    color: AppTokens.brandGold,
                  ),
                ),
            ],
          ),
          TextField(
            controller: _controller,
            maxLines: 4,
            maxLength: 500,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: '说说这本书哪里打动你…',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            (text: _controller.text.trim(), score: _score),
          ),
          child: const Text('发布'),
        ),
      ],
    );
  }
}

class _ReviewRow extends ConsumerWidget {
  const _ReviewRow({required this.bookId, required this.review});

  final String bookId;
  final Review review;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.pageH2,
        vertical: AppTokens.space8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: AppTokens.brandOrange10,
                child: Text(
                  review.userName.isEmpty ? '读' : review.userName.characters.first,
                  style: const TextStyle(
                    fontSize: AppTokens.fontSize11,
                    color: AppTokens.brandOrange,
                  ),
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              Text(
                review.userName,
                style: const TextStyle(
                  fontSize: AppTokens.fontSize12,
                  color: AppTokens.textSecondary,
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              for (var i = 0; i < 5; i++)
                Icon(
                  i < review.score ? Icons.star : Icons.star_border,
                  size: 11,
                  color: AppTokens.brandGold,
                ),
              const Spacer(),
              if (review.isMine)
                const Text(
                  '我的',
                  style: TextStyle(
                    fontSize: AppTokens.fontSize11,
                    color: AppTokens.brandOrange,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            review.content,
            style: const TextStyle(
              fontSize: AppTokens.fontSize14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppTokens.space4),
          InkWell(
            onTap: () async {
              try {
                await ref.read(appGraphProvider).reviews.likeReview(review.id);
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('点赞失败，请稍后重试')),
                  );
                }
              }
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.thumb_up_outlined,
                  size: 13,
                  color: AppTokens.textTertiary,
                ),
                const SizedBox(width: 4),
                Text(
                  '${review.likeCount}',
                  style: const TextStyle(
                    fontSize: AppTokens.fontSize11,
                    color: AppTokens.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
