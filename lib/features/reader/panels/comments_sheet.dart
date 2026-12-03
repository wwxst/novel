import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../bootstrap/providers.dart';
import '../../../design/tokens.dart';
import '../../../domain/models/library.dart';

/// 评论面板：书评列表 + 发表（真实写入本地库；配置后端后可同步）。
class CommentsSheet extends ConsumerStatefulWidget {
  const CommentsSheet({
    super.key,
    required this.bookId,
    required this.palette,
    required this.onClose,
  });

  final String bookId;
  final ReaderThemePalette palette;
  final VoidCallback onClose;

  @override
  ConsumerState<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends ConsumerState<CommentsSheet> {
  final TextEditingController _text = TextEditingController();
  int _score = 5;
  bool _submitting = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final content = _text.text.trim();
    if (content.isEmpty) return;
    setState(() => _submitting = true);
    try {
      final app = ref.read(appSettingsProvider);
      final result = await ref.read(appGraphProvider).reviews.addReview(
            bookId: widget.bookId,
            userName: app.nickname,
            content: content,
            score: _score,
          );
      _text.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result.remote
                  ? '评论已发布'
                  : '评论已保存在本机（登录并配置服务端后会同步）',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reviews = ref.watch(reviewsProvider(widget.bookId));
    return Positioned.fill(
      child: Material(
        color: Colors.black.withValues(alpha: 0.35),
        child: GestureDetector(
          onTap: widget.onClose,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: GestureDetector(
              onTap: () {},
              child: Container(
                height: MediaQuery.sizeOf(context).height * 0.75,
                decoration: BoxDecoration(
                  color: widget.palette.menuBackground,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppTokens.radiusSheet),
                  ),
                ),
                child: Column(
                  children: [
                    SizedBox(
                      height: 48,
                      child: Row(
                        children: [
                          const SizedBox(width: AppTokens.space16),
                          Text(
                            '书评',
                            style: TextStyle(
                              color: widget.palette.text,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: widget.onClose,
                            icon: Icon(
                              Icons.close,
                              color: widget.palette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: reviews.when(
                        loading: () => const Center(
                          child: CircularProgressIndicator(),
                        ),
                        error: (e, _) => Center(
                          child: Text(
                            '加载失败：$e',
                            style: TextStyle(color: widget.palette.textSecondary),
                          ),
                        ),
                        data: (items) {
                          if (items.isEmpty) {
                            return Center(
                              child: Text(
                                '还没有书评，来写第一条吧',
                                style: TextStyle(
                                  color: widget.palette.textSecondary,
                                ),
                              ),
                            );
                          }
                          return ListView.separated(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppTokens.space16,
                            ),
                            itemCount: items.length,
                            separatorBuilder: (_, _) => Divider(
                              height: 0.5,
                              color: widget.palette.textSecondary
                                  .withValues(alpha: 0.2),
                            ),
                            itemBuilder: (context, index) =>
                                _ReviewTile(review: items[index], palette: widget.palette),
                          );
                        },
                      ),
                    ),
                    _Composer(
                      palette: widget.palette,
                      controller: _text,
                      score: _score,
                      submitting: _submitting,
                      onScoreChanged: (v) => setState(() => _score = v),
                      onSubmit: _submit,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review, required this.palette});

  final Review review;
  final ReaderThemePalette palette;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTokens.space12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: palette.controlBackground,
                child: Text(
                  review.userName.isEmpty ? '读' : review.userName.characters.first,
                  style: TextStyle(color: palette.text, fontSize: 12),
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              Text(
                review.userName,
                style: TextStyle(color: palette.textSecondary, fontSize: 12),
              ),
              const SizedBox(width: AppTokens.space8),
              _Stars(score: review.score, color: palette.highlight),
              const Spacer(),
              if (review.isMine)
                Text(
                  '我的',
                  style: TextStyle(color: palette.highlight, fontSize: 11),
                ),
            ],
          ),
          const SizedBox(height: AppTokens.space8),
          Text(
            review.content,
            style: TextStyle(color: palette.text, fontSize: 14, height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _Stars extends StatelessWidget {
  const _Stars({required this.score, required this.color});
  final int score;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 5; i++)
          Icon(
            i < score ? Icons.star : Icons.star_border,
            size: 12,
            color: color,
          ),
      ],
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.palette,
    required this.controller,
    required this.score,
    required this.submitting,
    required this.onScoreChanged,
    required this.onSubmit,
  });

  final ReaderThemePalette palette;
  final TextEditingController controller;
  final int score;
  final bool submitting;
  final ValueChanged<int> onScoreChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.space12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Text(
                  '评分',
                  style: TextStyle(color: palette.textSecondary, fontSize: 12),
                ),
                const SizedBox(width: AppTokens.space8),
                for (var i = 1; i <= 5; i++)
                  GestureDetector(
                    onTap: () => onScoreChanged(i),
                    child: Icon(
                      i <= score ? Icons.star : Icons.star_border,
                      size: 20,
                      color: palette.highlight,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppTokens.space8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    style: TextStyle(color: palette.text, fontSize: 14),
                    maxLines: 1,
                    decoration: InputDecoration(
                      hintText: '写书评…',
                      hintStyle: TextStyle(color: palette.textSecondary),
                      filled: true,
                      fillColor: palette.controlBackground.withValues(
                        alpha: 0.5,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          AppTokens.radiusReaderControl,
                        ),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.space12,
                        vertical: AppTokens.space8,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppTokens.space8),
                FilledButton(
                  onPressed: submitting ? null : onSubmit,
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.highlight,
                  ),
                  child: Text(submitting ? '发布中' : '发布'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
