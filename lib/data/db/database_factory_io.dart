import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';

/// 原生平台：返回 (factory, 数据库路径)。
/// 路径放在应用支持目录下的 `novel/` 子目录，避免与系统文件混放。
Future<(DatabaseFactory, String)> resolveDatabase(String name) async {
  final dir = await getApplicationSupportDirectory();
  final target = Directory('${dir.path}/novel');
  if (!await target.exists()) {
    await target.create(recursive: true);
  }
  return (databaseFactoryIo, '${target.path}/$name');
}
