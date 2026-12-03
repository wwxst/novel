import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../bootstrap/providers.dart';
import '../../design/tokens.dart';
import '../../features/reader/reader_screen.dart';
import '../../reader/layout/position_restorer.dart';
import '../../widgets/state_views.dart';

/// 书签与笔记页：书签列表 + 划线笔记列表，支持跳转与删除。
class AnnotationsScreen extends ConsumerStatefulWidget {
  const AnnotationsScreen({super.key, required this.bookId});

  final String bookId;

  @override
  ConsumerState<AnnotationsScreen> createState() => _AnnotationsScreenState();
}

class _AnnotationsScreenState extends ConsumerState<AnnotationsScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final bookmarks = ref.watch(bookmarksProvider(widget.bookId));
    final highlights = ref.watch(highlightsProvider(widget.bookId));
    return Scaffold(
      appBar: AppBar(title: const Text('书签与笔记')),
      body: Column(
        children: [
          SizedBox(
            height: 44,
            child: Row(
              children: [
                const SizedBox(width: AppTokens.pageH2),
                _Tab(
                  label: '书签',
                  selected: _tab == 0,
                  onTap: () => setState(() => _tab = 0),
                ),
                _Tab(
                  label: '划线笔记',
                  selected: _tab == 1,
                  onTap: () => setState(() => _tab = 1),
                ),
              ],
            ),
          ),
          const Divider(height: 0.5),
          Expanded(
            child: _tab == 0
                ? bookmarks.when(
                    loading: () => const LoadingView(),
                    error: (e, _) => ErrorView(
                      error: e,
                      onRetry: () =>
                          ref.invalidate(bookmarksProvider(widget.bookId)),
                    ),
                    data: (items) {
                      if (items.isEmpty) {
                        return const EmptyView(
                          message: '还没有书签',
                          icon: Icons.bookmark_border,
                        );
                      }
                      return ListView.separated(
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const Divider(height: 0.5),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return ListTile(
                            title: Text(
                              item.chapterTitle,
                              style: const TextStyle(
                                fontSize: AppTokens.fontSize14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            subtitle: Text(
                              item.snippet,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: AppTokens.fontSize12,
                              ),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline, size: 18),
                              onPressed: () => ref
                                  .read(appGraphProvider)
                                  .annotations
                                  .removeBookmark(item.id),
                            ),
                            onTap: () => _open(
                              context,
                              chapterId: item.chapterId,
                              paragraphIndex: item.paragraphIndex,
                              charOffsetInParagraph:
                                  item.charOffsetInParagraph,
                            ),
                          );
                        },
                      );
                    },
                  )
                : highlights.when(
                    loading: () => const LoadingView(),
                    error: (e, _) => ErrorView(
                      error: e,
                      onRetry: () =>
                          ref.invalidate(highlightsProvider(widget.bookId)),
                    ),
                    data: (items) {
                      if (items.isEmpty) {
                        return const EmptyView(
                          message: '还没有划线',
                          icon: Icons.border_color_outlined,
                        );
                      }
                      return ListView.separated(
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const Divider(height: 0.5),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return ListTile(
                            title: Text(
                              item.text,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: AppTokens.fontSize14,
                              ),
                            ),
                            subtitle: Text(
                              '${item.chapterTitle}'
                              '${item.note.isEmpty ? '' : ' · ${item.note}'}',
                              style: const TextStyle(
                                fontSize: AppTokens.fontSize12,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: '复制',
                                  icon: const Icon(Icons.copy, size: 18),
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(text: item.text),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('已复制划线内容'),
                                      ),
                                    );
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                  ),
                                  onPressed: () => ref
                                      .read(appGraphProvider)
                                      .annotations
                                      .removeHighlight(item.id),
                                ),
                              ],
                            ),
                            onTap: () => _open(
                              context,
                              chapterId: item.chapterId,
                              paragraphIndex: item.paragraphIndex,
                              charOffsetInParagraph: item.startOffset,
                              isContentIndex: true,
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  /// 打开阅读器并精确定位到书签/划线的段落位置。
  ///
  /// 书签存的是排版块下标，划线存的是正文块下标（合成标题时需 +1），
  /// 由 `initialAnchorIsContentIndex` 区分，阅读器分页后再换算。
  void _open(
    BuildContext context, {
    required String chapterId,
    int paragraphIndex = 0,
    int charOffsetInParagraph = 0,
    bool isContentIndex = false,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReaderScreen(
          bookId: widget.bookId,
          initialChapterId: chapterId,
          initialAnchor: ProgressAnchor(
            chapterId: chapterId,
            paragraphIndex: paragraphIndex,
            charOffsetInParagraph: charOffsetInParagraph,
          ),
          initialAnchorIsContentIndex: isContentIndex,
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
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
