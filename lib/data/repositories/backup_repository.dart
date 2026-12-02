import 'dart:convert';

import 'package:sembast/sembast.dart';

import '../db/app_database.dart';

/// 数据备份与恢复（导出/导入 JSON）。
///
/// 备份范围：书架、阅读历史、进度、书签、划线笔记、搜索历史、阅读设置。
/// 不包含：书籍缓存与正文缓存（可重新拉取）。
class BackupRepository {
  BackupRepository(this._db);

  final AppDatabase _db;

  static const int formatVersion = 1;

  /// 导出全部用户数据为 JSON 字符串。
  Future<String> exportJson() async {
    final payload = <String, dynamic>{
      'format_version': formatVersion,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'shelf': await _dump(AppDatabase.shelf),
      'history': await _dump(AppDatabase.history),
      'progress': await _dump(AppDatabase.progress),
      'chapter_progress': await _dump(AppDatabase.chapterProgress),
      'search_history': await _dump(AppDatabase.searchHistory),
      'bookmarks': await _dump(AppDatabase.bookmarks),
      'highlights': await _dump(AppDatabase.highlights),
      'reviews': await _dump(AppDatabase.reviews),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<Map<String, Map<String, Object?>>> _dump(
    StoreRef<String, Map<String, Object?>> store,
  ) async {
    final records = await store.find(_db.db);
    return {
      for (final r in records) r.key: Map<String, Object?>.from(r.value),
    };
  }

  /// 从 JSON 恢复。返回导入的记录数；格式不兼容时抛 [FormatException]。
  Future<int> importJson(String raw) async {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('备份文件格式不正确');
    }
    final version = (decoded['format_version'] as num?)?.toInt();
    if (version == null || version > formatVersion) {
      throw FormatException('不支持的备份版本：$version');
    }
    final stores = <StoreRef<String, Map<String, Object?>>, String>{
      AppDatabase.shelf: 'shelf',
      AppDatabase.history: 'history',
      AppDatabase.progress: 'progress',
      AppDatabase.chapterProgress: 'chapter_progress',
      AppDatabase.searchHistory: 'search_history',
      AppDatabase.bookmarks: 'bookmarks',
      AppDatabase.highlights: 'highlights',
      AppDatabase.reviews: 'reviews',
    };
    var imported = 0;
    await _db.db.transaction((txn) async {
      for (final entry in stores.entries) {
        final section = decoded[entry.value];
        if (section is! Map<String, dynamic>) continue;
        for (final record in section.entries) {
          final value = record.value;
          if (value is! Map<String, dynamic>) continue;
          await entry.key.record(record.key).put(txn, value);
          imported++;
        }
      }
    });
    return imported;
  }

  /// 清空全部用户数据（保留书籍缓存）。
  Future<void> clearAll() async {
    await _db.db.transaction((txn) async {
      for (final store in [
        AppDatabase.shelf,
        AppDatabase.history,
        AppDatabase.progress,
        AppDatabase.chapterProgress,
        AppDatabase.searchHistory,
        AppDatabase.bookmarks,
        AppDatabase.highlights,
        AppDatabase.reviews,
      ]) {
        await store.delete(txn);
      }
    });
  }
}
