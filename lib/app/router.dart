import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/book_detail/book_detail_screen.dart';
import '../features/downloads/downloads_screen.dart';
import '../features/category/category_screen.dart';
import '../features/home/home_screen.dart';
import '../features/mine/mine_screen.dart';
import '../features/rank/rank_screen.dart';
import '../features/reader/reader_entry.dart';
import '../features/search/search_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/shelf/shelf_screen.dart';
import '../features/history/history_screen.dart';
import '../features/messages/messages_screen.dart';
import '../features/login/login_screen.dart';
import '../features/annotations/annotations_screen.dart';
import 'shell.dart';

/// 路由表（path URL，Web 深链可用）。
///
/// 注意：
/// - `/book/:bookId`（独立详情页）与 `/read/:bookId`（沉浸阅读）是两个不同 UI；
/// - 正文页码不进 URL，按段落锚点定位；
/// - Web 浏览器后退离开阅读器，不劫持 history。
GoRouter buildRouter() {
  return GoRouter(
    initialLocation: '/home',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/category',
                builder: (context, state) => const CategoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/shelf',
                builder: (context, state) => const ShelfScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/mine',
                builder: (context, state) => const MineScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/search',
        builder: (context, state) => SearchScreen(
          initialQuery: state.uri.queryParameters['q'],
        ),
      ),
      GoRoute(
        path: '/rank/:tabId',
        builder: (context, state) =>
            RankScreen(tabId: state.pathParameters['tabId']!),
      ),
      GoRoute(
        path: '/book/:bookId',
        builder: (context, state) =>
            BookDetailScreen(bookId: state.pathParameters['bookId']!),
      ),
      GoRoute(
        path: '/read/:bookId',
        builder: (context, state) => ReaderEntry(
          bookId: state.pathParameters['bookId']!,
          chapterId: state.uri.queryParameters['chapter'],
        ),
      ),
      GoRoute(
        path: '/downloads/:bookId',
        builder: (context, state) => DownloadsScreen(
          bookId: state.pathParameters['bookId']!,
          bookName: state.uri.queryParameters['name'] ?? '',
        ),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/history',
        builder: (context, state) => const HistoryScreen(),
      ),
      GoRoute(
        path: '/messages',
        builder: (context, state) => const MessagesScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/annotations/:bookId',
        builder: (context, state) =>
            AnnotationsScreen(bookId: state.pathParameters['bookId']!),
      ),
      GoRoute(
        path: '/404',
        builder: (context, state) => const _NotFoundScreen(),
      ),
    ],
    errorBuilder: (context, state) => const _NotFoundScreen(),
  );
}

class _NotFoundScreen extends StatelessWidget {
  const _NotFoundScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('页面不存在')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('页面不存在或已删除'),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.go('/home'),
              child: const Text('回到书城'),
            ),
          ],
        ),
      ),
    );
  }
}
