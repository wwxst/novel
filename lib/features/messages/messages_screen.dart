import 'package:material_ui/material_ui.dart';

import '../../design/tokens.dart';
import '../../widgets/state_views.dart';

/// 消息页。
///
/// 真实推送需要后端与推送服务；当前不伪造消息，
/// 只展示系统公告与功能说明，避免「假消息列表」。
class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('消息')),
      body: const Column(
        children: [
          Expanded(
            child: EmptyView(
              message: '暂无消息',
              icon: Icons.notifications_none,
            ),
          ),
          Padding(
            padding: EdgeInsets.all(AppTokens.pageH2),
            child: Text(
              '消息推送将在接入服务端后开放',
              style: TextStyle(
                fontSize: AppTokens.fontSize12,
                color: AppTokens.textTertiary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
