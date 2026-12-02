import 'package:sembast/sembast.dart';

import 'database_factory_io.dart'
    if (dart.library.js_interop) 'database_factory_web.dart'
    as platform;

/// 本地数据库（sembast）。
///
/// 选型说明：Gate 0 实测 drift 的 Web 端需要额外下载 sqlite3 wasm 二进制，
/// 而仓库要求离线可构建；sembast 为纯 Dart，三端同构，体积增量 < 1KB（gzip），
/// 满足「个人维护、单包、少依赖」的约束。本书规模下查询复杂度不是瓶颈。
class AppDatabase {
  AppDatabase._(this.db);

  final Database db;

  static StoreRef<String, Map<String, Object?>> get books =>
      stringMapStoreFactory.store('books');
  static StoreRef<String, Map<String, Object?>> get shelf =>
      stringMapStoreFactory.store('shelf');
  static StoreRef<String, Map<String, Object?>> get history =>
      stringMapStoreFactory.store('history');
  static StoreRef<String, Map<String, Object?>> get progress =>
      stringMapStoreFactory.store('progress');
  static StoreRef<String, Map<String, Object?>> get chapterProgress =>
      stringMapStoreFactory.store('chapter_progress');
  static StoreRef<String, Map<String, Object?>> get searchHistory =>
      stringMapStoreFactory.store('search_history');
  static StoreRef<String, Map<String, Object?>> get bookmarks =>
      stringMapStoreFactory.store('bookmarks');
  static StoreRef<String, Map<String, Object?>> get highlights =>
      stringMapStoreFactory.store('highlights');
  static StoreRef<String, Map<String, Object?>> get reviews =>
      stringMapStoreFactory.store('reviews');
  static StoreRef<String, Map<String, Object?>> get chapters =>
      stringMapStoreFactory.store('chapters');
  static StoreRef<String, Map<String, Object?>> get readingTime =>
      stringMapStoreFactory.store('reading_time');
  static StoreRef<String, Map<String, Object?>> get meta =>
      stringMapStoreFactory.store('meta');

  /// 打开数据库。测试可传 [factory] 与内存路径。
  static Future<AppDatabase> open({
    DatabaseFactory? factory,
    String? path,
    String name = 'novel.db',
  }) async {
    DatabaseFactory f;
    String dbPath;
    if (factory != null) {
      f = factory;
      dbPath = path ?? name;
    } else {
      final resolved = await platform.resolveDatabase(name);
      f = resolved.$1;
      dbPath = resolved.$2;
    }
    final db = await f.openDatabase(dbPath, version: 1);
    return AppDatabase._(db);
  }

  Future<void> close() => db.close();
}
