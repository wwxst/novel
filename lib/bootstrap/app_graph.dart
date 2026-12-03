import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/api/catalog_api.dart';
import '../data/api/mock_api.dart';
import '../data/api/remote_api.dart';
import '../data/db/app_database.dart';
import '../data/repositories/annotation_repository.dart';
import '../data/repositories/backup_repository.dart';
import '../data/repositories/book_repository.dart';
import '../data/repositories/chapter_repository.dart';
import '../data/repositories/download_repository.dart';
import '../data/repositories/progress_repository.dart';
import '../data/repositories/review_repository.dart';
import '../data/repositories/search_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/shelf_repository.dart';
import '../data/sync/sync_service.dart';
import '../domain/models/reader_settings.dart';

/// 应用依赖装配（唯一装配点）。
///
/// 测试通过构造本类并注入内存数据库/假 API 来复用同一套装配逻辑。
class AppGraph {
  AppGraph._({
    required this.db,
    required this.settings,
    required this.api,
    required this.books,
    required this.chapters,
    required this.downloads,
    required this.shelf,
    required this.progress,
    required this.search,
    required this.annotations,
    required this.reviews,
    required this.backup,
    required this.sync,
  });

  final AppDatabase db;
  final SettingsRepository settings;
  final CatalogApi api;
  final BookRepository books;
  final ChapterRepository chapters;
  final DownloadRepository downloads;
  final ShelfRepository shelf;
  final ProgressRepository progress;
  final SearchRepository search;
  final AnnotationRepository annotations;
  final ReviewRepository reviews;
  final BackupRepository backup;
  final SyncService sync;

  AppSettings get appSettings => settings.readApp();
  ReaderSettings get readerSettings => settings.readReader();

  /// 真实装配：打开数据库、读取设置、按 dataSource 选择 API。
  static Future<AppGraph> create({
    AppDatabase? database,
    SharedPreferences? prefs,
    String? apiBaseUrl,
    bool startAutoFlush = true,
  }) async {
    final db = database ?? await AppDatabase.open();
    final preferences = prefs ?? await SharedPreferences.getInstance();
    final settings = SettingsRepository(preferences);
    final app = settings.readApp();

    final baseUrl = (apiBaseUrl ?? app.apiBaseUrl).trim();
    final CatalogApi api;
    if (app.dataSource == 'remote' && baseUrl.isNotEmpty) {
      api = RemoteApi(baseUrl: baseUrl, authToken: app.authToken);
    } else {
      api = MockApi(scenario: _scenarioOf(app.mockScenario));
    }

    final books = BookRepository(api, db);
    final chapters = ChapterRepository(api, db);
    final downloads = DownloadRepository(chapters, db);
    final shelf = ShelfRepository(db);
    final progress = ProgressRepository(db);
    final search = SearchRepository(api, db);
    final annotations = AnnotationRepository(db);
    final reviews = ReviewRepository(db, api);
    final backup = BackupRepository(db);
    final sync = SyncService(
      baseUrl: baseUrl,
      db: db,
      progressRepository: progress,
      shelfRepository: shelf,
    );
    if (app.isLoggedIn && baseUrl.isNotEmpty) {
      sync.configure(token: app.authToken, deviceId: app.deviceId);
      if (startAutoFlush) {
        // 已登录：启动即拉一次云端状态，之后每 5 分钟自动同步。
        unawaited(() async {
          try {
            await sync.syncNow();
          } catch (_) {
            // 启动时网络不可用不阻塞 UI；周期同步会重试。
          }
        }());
        sync.startPeriodic();
      }
    }
    if (startAutoFlush) progress.startAutoFlush();

    return AppGraph._(
      db: db,
      settings: settings,
      api: api,
      books: books,
      chapters: chapters,
      downloads: downloads,
      shelf: shelf,
      progress: progress,
      search: search,
      annotations: annotations,
      reviews: reviews,
      backup: backup,
      sync: sync,
    );
  }

  static MockScenario _scenarioOf(String value) => switch (value) {
        'empty' => MockScenario.empty,
        'error' => MockScenario.error,
        'slow' => MockScenario.slow,
        _ => MockScenario.normal,
      };

  /// 切换 Mock 场景（仅 debug / 设置页使用）。
  void setMockScenario(MockScenario scenario) {
    final current = api;
    if (current is MockApi) current.scenario = scenario;
  }

  Future<void> dispose() async {
    progress.stopAutoFlush();
    sync.stopPeriodic();
    await settings.dispose();
    await db.close();
  }
}
