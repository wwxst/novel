import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../bootstrap/providers.dart';
import '../../design/tokens.dart';
import '../../data/api/mock_api.dart';
import '../../domain/errors.dart';

/// 应用设置：阅读默认值、数据源、Mock 场景、备份与恢复。
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appSettingsProvider);
    final reader = ref.watch(readerSettingsProvider);
    final graph = ref.read(appGraphProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        children: [
          const _SectionHeader('阅读'),
          ListTile(
            title: const Text('默认字号'),
            subtitle: Text('${reader.fontSizeDp} dp'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _pickFontSize(context, ref, reader.fontSizeDp),
          ),
          ListTile(
            title: const Text('默认翻页'),
            subtitle: Text(reader.turnMode.label),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _pickPageTurn(context, ref, reader.pageTurnMode),
          ),
          SwitchListTile(
            title: const Text('两端对齐'),
            value: reader.justify,
            onChanged: (v) =>
                ref.read(readerSettingsProvider.notifier).setJustify(v),
          ),
          const Divider(height: 0.5),
          const _SectionHeader('数据'),
          ListTile(
            title: const Text('数据源'),
            subtitle: Text(app.dataSource == 'mock' ? '内置演示数据' : '自有服务端'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _pickDataSource(context, ref, app.dataSource),
          ),
          if (app.dataSource == 'mock')
            ListTile(
              title: const Text('演示场景'),
              subtitle: Text(_scenarioLabel(app.mockScenario)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _pickScenario(context, ref, app.mockScenario),
            ),
          ListTile(
            title: const Text('服务端地址'),
            subtitle: Text(
              app.apiBaseUrl.isEmpty ? '未配置（账号/同步不可用）' : app.apiBaseUrl,
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _editApiBaseUrl(context, ref, app.apiBaseUrl),
          ),
          const Divider(height: 0.5),
          const _SectionHeader('备份与恢复'),
          ListTile(
            leading: const Icon(Icons.upload_file),
            title: const Text('导出备份'),
            subtitle: const Text('复制 JSON 到剪贴板'),
            onTap: () async {
              final json = await graph.backup.exportJson();
              await Clipboard.setData(ClipboardData(text: json));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('备份已复制到剪贴板')),
                );
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.download_outlined),
            title: const Text('从剪贴板恢复'),
            onTap: () => _importFromClipboard(context, ref),
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever_outlined),
            title: const Text('清空全部用户数据'),
            subtitle: const Text('书架、历史、进度、书签、笔记、书评'),
            onTap: () => _clearAll(context, ref),
          ),
          const Divider(height: 0.5),
          const _SectionHeader('关于'),
          const ListTile(
            title: Text('版本'),
            subtitle: Text('0.1.0 (Tier A)'),
          ),
          const ListTile(
            title: Text('说明'),
            subtitle: Text(
              '本应用为自研小说阅读器；正文与封面为仓库内自写测试素材。',
            ),
          ),
        ],
      ),
    );
  }

  String _scenarioLabel(String value) => switch (value) {
        'empty' => '空数据',
        'error' => '网络错误',
        'slow' => '慢加载',
        _ => '正常',
      };

  Future<void> _pickFontSize(
    BuildContext context,
    WidgetRef ref,
    int current,
  ) async {
    final steps = [13, 15, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 32, 36, 40, 44];
    final selected = await showModalBottomSheet<int>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          children: [
            for (final size in steps)
              ListTile(
                title: Text('$size dp'),
                trailing: size == current ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(sheetContext, size),
              ),
          ],
        ),
      ),
    );
    if (selected != null) {
      await ref.read(readerSettingsProvider.notifier).setFontSize(selected);
    }
  }

  Future<void> _pickPageTurn(
    BuildContext context,
    WidgetRef ref,
    int current,
  ) async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final mode in PageTurnModeOptions.values)
              ListTile(
                title: Text(mode.label),
                trailing: mode.value == current ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(sheetContext, mode.value),
              ),
          ],
        ),
      ),
    );
    if (selected != null) {
      await ref.read(readerSettingsProvider.notifier).setPageTurnMode(selected);
    }
  }

  Future<void> _pickDataSource(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('内置演示数据（mock）'),
              trailing: current == 'mock' ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(sheetContext, 'mock'),
            ),
            ListTile(
              title: const Text('自有服务端（remote）'),
              subtitle: const Text('需要已部署 backend/'),
              trailing: current == 'remote' ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(sheetContext, 'remote'),
            ),
          ],
        ),
      ),
    );
    if (selected != null && selected != current) {
      await ref.read(appSettingsProvider.notifier).setDataSource(selected);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('数据源已切换，重启应用后生效')),
        );
      }
    }
  }

  Future<void> _pickScenario(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final entry in const {
              'normal': '正常',
              'empty': '空数据',
              'error': '网络错误',
              'slow': '慢加载',
            }.entries)
              ListTile(
                title: Text(entry.value),
                trailing:
                    entry.key == current ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(sheetContext, entry.key),
              ),
          ],
        ),
      ),
    );
    if (selected != null) {
      await ref.read(appSettingsProvider.notifier).setMockScenario(selected);
      ref.read(appGraphProvider).setMockScenario(
            switch (selected) {
              'empty' => MockScenario.empty,
              'error' => MockScenario.error,
              'slow' => MockScenario.slow,
              _ => MockScenario.normal,
            },
          );
    }
  }

  Future<void> _editApiBaseUrl(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _ServerUrlDialog(initial: current),
    );
    if (value != null) {
      final app = ref.read(appSettingsProvider);
      await ref
          .read(appSettingsProvider.notifier)
          .update(app.copyWith(apiBaseUrl: value));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已保存，重启应用后生效')),
        );
      }
    }
  }

  Future<void> _importFromClipboard(BuildContext context, WidgetRef ref) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || text.trim().isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('剪贴板为空')),
        );
      }
      return;
    }
    try {
      final count =
          await ref.read(appGraphProvider).backup.importJson(text.trim());
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('已恢复 $count 条记录')),
        );
      }
    } on FormatException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('备份格式错误：${e.message}')),
        );
      }
    } on DataError catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.userMessage)),
        );
      }
    }
  }

  Future<void> _clearAll(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('清空全部用户数据？'),
        content: const Text('此操作不可撤销，建议先导出备份。'),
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
      await ref.read(appGraphProvider).backup.clearAll();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已清空')),
        );
      }
    }
  }
}

/// 翻页模式选项（与 ReaderSettings 的 1..5 对应）。
enum PageTurnModeOptions {
  curl(1, '仿真'),
  cover(2, '覆盖'),
  slide(3, '平移'),
  vertical(4, '上下'),
  none(5, '无动画');

  const PageTurnModeOptions(this.value, this.label);
  final int value;
  final String label;
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.pageH2,
        AppTokens.space16,
        AppTokens.pageH2,
        AppTokens.space8,
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: AppTokens.fontSize12,
          color: AppTokens.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// 服务端地址编辑对话框：控制器随对话框 State 释放。
class _ServerUrlDialog extends StatefulWidget {
  const _ServerUrlDialog({required this.initial});

  final String initial;

  @override
  State<_ServerUrlDialog> createState() => _ServerUrlDialogState();
}

class _ServerUrlDialogState extends State<_ServerUrlDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('服务端地址'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.url,
        decoration: const InputDecoration(
          hintText: 'https://your-server.example.com',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('保存'),
        ),
      ],
    );
  }
}
