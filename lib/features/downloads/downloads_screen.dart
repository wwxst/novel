import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../bootstrap/providers.dart';
import '../../design/tokens.dart';

/// 下载管理页：整本下载、进度、取消、清理缓存。
class DownloadsScreen extends ConsumerStatefulWidget {
  const DownloadsScreen({super.key, required this.bookId, this.bookName = ''});

  final String bookId;
  final String bookName;

  @override
  ConsumerState<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends ConsumerState<DownloadsScreen> {
  int? _cacheBytes;

  @override
  void initState() {
    super.initState();
    _refreshCache();
  }

  Future<void> _refreshCache() async {
    final bytes =
        await ref.read(appGraphProvider).downloads.totalCacheBytes();
    if (mounted) setState(() => _cacheBytes = bytes);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(downloadStateProvider(widget.bookId));
    final current = state.value;
    return Scaffold(
      appBar: AppBar(title: const Text('下载管理')),
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.pageH2),
        children: [
          Text(
            widget.bookName.isEmpty ? widget.bookId : widget.bookName,
            style: const TextStyle(
              fontSize: AppTokens.fontSize18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppTokens.space16),
          if (current == null)
            const Text(
              '尚未下载本书',
              style: TextStyle(color: AppTokens.textSecondary),
            )
          else ...[
            LinearProgressIndicator(value: current.progress),
            const SizedBox(height: AppTokens.space8),
            Text(
              current.downloading
                  ? '下载中 ${current.done}/${current.total}'
                  : '已下载 ${current.done}/${current.total}'
                      '${current.failed > 0 ? '（失败 ${current.failed}）' : ''}',
              style: const TextStyle(fontSize: AppTokens.fontSize12),
            ),
            if (current.lastError != null)
              Padding(
                padding: const EdgeInsets.only(top: AppTokens.space4),
                child: Text(
                  '错误：${current.lastError}',
                  style: const TextStyle(
                    fontSize: AppTokens.fontSize11,
                    color: AppTokens.badgeHot,
                  ),
                ),
              ),
          ],
          const SizedBox(height: AppTokens.space20),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: current?.downloading == true
                      ? null
                      : () async {
                          await ref
                              .read(appGraphProvider)
                              .downloads
                              .downloadBook(widget.bookId);
                          await _refreshCache();
                        },
                  child: Text(current?.downloading == true ? '下载中…' : '下载整本'),
                ),
              ),
              if (current?.downloading == true) ...[
                const SizedBox(width: AppTokens.space12),
                OutlinedButton(
                  onPressed: () => ref
                      .read(appGraphProvider)
                      .downloads
                      .cancel(widget.bookId),
                  child: const Text('取消'),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          OutlinedButton(
            onPressed: () async {
              await ref
                  .read(appGraphProvider)
                  .downloads
                  .removeDownload(widget.bookId);
              await _refreshCache();
            },
            child: const Text('删除本书缓存'),
          ),
          const Divider(height: AppTokens.space24 * 2),
          Text(
            '当前缓存：${_formatBytes(_cacheBytes)}',
            style: const TextStyle(color: AppTokens.textSecondary),
          ),
          const SizedBox(height: AppTokens.space8),
          OutlinedButton(
            onPressed: () async {
              await ref.read(appGraphProvider).downloads.clearAllCache();
              await _refreshCache();
            },
            child: const Text('清空全部缓存'),
          ),
          const SizedBox(height: AppTokens.space24),
          const Text(
            '离线阅读说明：已下载章节断网后可读；未缓存章节会显示明确的离线提示。',
            style: TextStyle(
              fontSize: AppTokens.fontSize12,
              color: AppTokens.textTertiary,
            ),
          ),
        ],
      ),
    );
  }

  static String _formatBytes(int? bytes) {
    if (bytes == null) return '—';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / 1024 / 1024).toStringAsFixed(2)} MB';
  }
}
