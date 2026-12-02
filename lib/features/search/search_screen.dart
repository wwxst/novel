import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../bootstrap/providers.dart';
import '../../design/tokens.dart';
import '../../domain/models/book.dart';
import '../../widgets/book_tile.dart';
import '../../widgets/state_views.dart';

/// 搜索页：入口（热词/历史）+ 结果（加载/空/错误）+ 联想。
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.initialQuery});

  final String? initialQuery;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();
  String? _query;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery != null && widget.initialQuery!.isNotEmpty) {
      _controller.text = widget.initialQuery!;
      _query = widget.initialQuery;
      WidgetsBinding.instance.addPostFrameCallback((_) => _runSearch(_query!));
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _runSearch(String keyword) async {
    final q = keyword.trim();
    if (q.isEmpty) return;
    setState(() => _query = q);
    await ref.read(appGraphProvider).search.saveKeyword(q);
    if (mounted) ref.invalidate(searchResultsProvider(q));
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (value.trim().isNotEmpty) _runSearch(value);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: AppTokens.space12),
          decoration: BoxDecoration(
            color: AppTokens.searchPillBg,
            borderRadius: BorderRadius.circular(AppTokens.radiusPill),
          ),
          child: Row(
            children: [
              const Icon(Icons.search, size: 18, color: AppTokens.textSecondary),
              const SizedBox(width: AppTokens.space8),
              Expanded(
                child: TextField(
                  controller: _controller,
                  focusNode: _focus,
                  textInputAction: TextInputAction.search,
                  onChanged: _onChanged,
                  onSubmitted: _runSearch,
                  style: const TextStyle(fontSize: AppTokens.fontSize14),
                  decoration: const InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: '搜索书名 / 作者 / 分类',
                    hintStyle: TextStyle(
                      color: AppTokens.textTertiary,
                      fontSize: AppTokens.fontSize14,
                    ),
                  ),
                ),
              ),
              if (_controller.text.isNotEmpty)
                GestureDetector(
                  onTap: () {
                    _controller.clear();
                    setState(() => _query = null);
                  },
                  child: const Icon(
                    Icons.cancel,
                    size: 16,
                    color: AppTokens.textTertiary,
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => _runSearch(_controller.text),
            child: const Text('搜索'),
          ),
        ],
      ),
      body: _query == null ? _SearchLanding(onKeyword: _runSearch) : _SearchResults(keyword: _query!),
    );
  }
}

class _SearchLanding extends ConsumerWidget {
  const _SearchLanding({required this.onKeyword});

  final ValueChanged<String> onKeyword;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hot = ref.watch(hotWordsProvider);
    final history = ref.watch(searchHistoryStreamProvider);
    return ListView(
      padding: const EdgeInsets.all(AppTokens.pageH2),
      children: [
        history.value?.isNotEmpty == true
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        '搜索历史',
                        style: TextStyle(
                          fontSize: AppTokens.fontSize14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () =>
                            ref.read(appGraphProvider).search.clearHistory(),
                        child: const Text(
                          '清空',
                          style: TextStyle(fontSize: AppTokens.fontSize12),
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: AppTokens.space8,
                    runSpacing: AppTokens.space8,
                    children: [
                      for (final item in history.value!)
                        _KeywordChip(
                          text: item.keyword,
                          onTap: () => onKeyword(item.keyword),
                          onRemove: () => ref
                              .read(appGraphProvider)
                              .search
                              .removeKeyword(item.keyword),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.space20),
                ],
              )
            : const SizedBox.shrink(),
        const Text(
          '热门搜索',
          style: TextStyle(
            fontSize: AppTokens.fontSize14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppTokens.space12),
        hot.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(AppTokens.space16),
            child: LoadingView(),
          ),
          error: (e, _) => ErrorView(
            error: e,
            onRetry: () => ref.invalidate(hotWordsProvider),
          ),
          data: (words) => Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space8,
            children: [
              for (final word in words)
                _KeywordChip(text: word, onTap: () => onKeyword(word)),
            ],
          ),
        ),
      ],
    );
  }
}

class _KeywordChip extends StatelessWidget {
  const _KeywordChip({required this.text, required this.onTap, this.onRemove});

  final String text;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTokens.radiusPill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppTokens.searchPillBg,
          borderRadius: BorderRadius.circular(AppTokens.radiusPill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              style: const TextStyle(
                fontSize: AppTokens.fontSize12,
                color: AppTokens.textPrimary,
              ),
            ),
            if (onRemove != null) ...[
              const SizedBox(width: AppTokens.space4),
              GestureDetector(
                onTap: onRemove,
                child: const Icon(
                  Icons.close,
                  size: 12,
                  color: AppTokens.textTertiary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SearchResults extends ConsumerWidget {
  const _SearchResults({required this.keyword});

  final String keyword;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = ref.watch(searchResultsProvider(keyword));
    return results.when(
      loading: () => const LoadingView(message: '搜索中'),
      error: (e, _) => ErrorView(
        error: e,
        onRetry: () => ref.invalidate(searchResultsProvider(keyword)),
      ),
      data: (books) {
        if (books.isEmpty) {
          return EmptyView(
            message: '没有找到「$keyword」相关内容',
            icon: Icons.search_off,
          );
        }
        return ListView.builder(
          itemCount: books.length,
          itemBuilder: (context, index) {
            final Book book = books[index];
            return BookTile(
              book: book,
              showAbstract: false,
              onTap: () => context.push('/book/${book.bookId}'),
            );
          },
        );
      },
    );
  }
}
