import 'package:sembast_web/sembast_web.dart';

/// Web：IndexedDB 持久化，路径参数即 IndexedDB 库名。
Future<(DatabaseFactory, String)> resolveDatabase(String name) async =>
    (databaseFactoryWeb, name);
