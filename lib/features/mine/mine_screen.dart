import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../bootstrap/providers.dart';
import '../../design/tokens.dart';

/// 我的：账号入口、阅读数据、设置、消息、备份。
class MineScreen extends ConsumerWidget {
  const MineScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appSettingsProvider);
    final shelf = ref.watch(shelfStreamProvider).value ?? const [];
    final history = ref.watch(historyStreamProvider).value ?? const [];

    return Scaffold(
      appBar: AppBar(title: const Text('我的')),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppTokens.pageH2),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppTokens.brandOrange10,
                  child: const Icon(
                    Icons.person,
                    color: AppTokens.brandOrange,
                    size: 30,
                  ),
                ),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        app.isLoggedIn ? app.nickname : '未登录',
                        style: const TextStyle(
                          fontSize: AppTokens.fontSize18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppTokens.space4),
                      Text(
                        app.isLoggedIn
                            ? '已开启云同步'
                            : '登录后可同步书架与阅读进度',
                        style: const TextStyle(
                          fontSize: AppTokens.fontSize12,
                          color: AppTokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: () => context.push('/login'),
                  child: Text(app.isLoggedIn ? '账号' : '登录'),
                ),
              ],
            ),
          ),
          const Divider(height: 0.5),
          Row(
            children: [
              Expanded(
                child: _StatCell(label: '书架', value: '${shelf.length}'),
              ),
              Expanded(
                child: _StatCell(label: '历史', value: '${history.length}'),
              ),
            ],
          ),
          const Divider(height: 0.5),
          _MenuItem(
            icon: Icons.history,
            label: '阅读历史',
            onTap: () => context.push('/history'),
          ),
          _MenuItem(
            icon: Icons.message_outlined,
            label: '消息',
            onTap: () => context.push('/messages'),
          ),
          _MenuItem(
            icon: Icons.settings_outlined,
            label: '设置',
            onTap: () => context.push('/settings'),
          ),
          _MenuItem(
            icon: Icons.backup_outlined,
            label: '数据备份与恢复',
            onTap: () => context.push('/settings'),
          ),
        ],
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTokens.space16),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: AppTokens.fontSize20,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            label,
            style: const TextStyle(
              fontSize: AppTokens.fontSize12,
              color: AppTokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, size: 20, color: AppTokens.textSecondary),
      title: Text(label, style: const TextStyle(fontSize: AppTokens.fontSize14)),
      trailing: const Icon(
        Icons.chevron_right,
        size: 18,
        color: AppTokens.textTertiary,
      ),
      onTap: onTap,
    );
  }
}
