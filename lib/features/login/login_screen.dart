import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../bootstrap/providers.dart';
import '../../design/tokens.dart';
import '../../domain/errors.dart';

/// 账号页：匿名登录 + 同步状态。
///
/// 后端未配置时明确提示「账号功能未开放」，不伪造登录成功。
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController _nickname = TextEditingController(text: '本地读者');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _nickname.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final graph = ref.read(appGraphProvider);
    if (!graph.sync.isConfigured) {
      setState(() {
        _error = '账号功能未开放：当前版本未配置服务端地址';
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final session = await graph.sync.loginAnonymous(
        _nickname.text.trim().isEmpty ? '读者' : _nickname.text.trim(),
      );
      await ref.read(appSettingsProvider.notifier).setSession(
            token: session.token,
            deviceId: session.deviceId,
            nickname: session.nickname,
          );
      graph.sync.startPeriodic();
      // 登录后立即双向同步一次；失败不回滚登录，错误留在页面。
      try {
        await graph.sync.syncNow();
      } on DataError catch (e) {
        if (mounted) setState(() => _error = '已登录，首次同步失败：${e.userMessage}');
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('登录成功，已开启云同步')),
        );
        Navigator.of(context).maybePop();
      }
    } on DataError catch (e) {
      setState(() => _error = e.userMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _syncNow() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final report = await ref.read(appGraphProvider).sync.syncNow();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '同步完成：合并书架 ${report.shelfMerged} 条，'
              '拉取进度 ${report.progressPulled} 条，'
              '上传进度 ${report.progressPushed} 条',
            ),
          ),
        );
      }
    } on DataError catch (e) {
      setState(() => _error = e.userMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appSettingsProvider);
    final configured = ref.read(appGraphProvider).sync.isConfigured;
    return Scaffold(
      appBar: AppBar(title: const Text('账号')),
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.pageH2),
        children: [
          if (!configured)
            Container(
              padding: const EdgeInsets.all(AppTokens.space12),
              decoration: BoxDecoration(
                color: AppTokens.bannerLogin,
                borderRadius: BorderRadius.circular(AppTokens.radiusCard),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, size: 18),
                  SizedBox(width: AppTokens.space8),
                  Expanded(
                    child: Text(
                      '账号功能未开放：需要先部署 backend/ 并配置 apiBaseUrl。',
                      style: TextStyle(fontSize: AppTokens.fontSize12),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppTokens.space16),
          if (app.isLoggedIn)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '当前账号：${app.nickname}',
                  style: const TextStyle(fontSize: AppTokens.fontSize16),
                ),
                const SizedBox(height: AppTokens.space4),
                Text(
                  '设备：${app.deviceId}',
                  style: const TextStyle(
                    fontSize: AppTokens.fontSize12,
                    color: AppTokens.textSecondary,
                  ),
                ),
                const SizedBox(height: AppTokens.space16),
                FilledButton(
                  onPressed: _busy ? null : _syncNow,
                  child: Text(_busy ? '同步中…' : '立即同步'),
                ),
                const SizedBox(height: AppTokens.space8),
                OutlinedButton(
                  onPressed: () async {
                    await ref.read(appGraphProvider).sync.logout();
                    await ref.read(appSettingsProvider.notifier).logout();
                  },
                  child: const Text('退出登录'),
                ),
              ],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _nickname,
                  decoration: const InputDecoration(
                    labelText: '昵称',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: AppTokens.space16),
                FilledButton(
                  onPressed: _busy ? null : _login,
                  child: Text(_busy ? '登录中…' : '匿名登录'),
                ),
                const SizedBox(height: AppTokens.space8),
                const Text(
                  '匿名登录仅创建本地设备身份，不采集手机号或第三方账号信息。',
                  style: TextStyle(
                    fontSize: AppTokens.fontSize12,
                    color: AppTokens.textSecondary,
                  ),
                ),
              ],
            ),
          if (_error != null) ...[
            const SizedBox(height: AppTokens.space16),
            Text(
              _error!,
              style: const TextStyle(color: AppTokens.badgeHot),
            ),
          ],
        ],
      ),
    );
  }
}
