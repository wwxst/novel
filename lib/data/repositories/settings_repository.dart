import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/reader_settings.dart';

/// 设置仓储：阅读设置 + 应用设置，使用 shared_preferences KV。
class SettingsRepository {
  SettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  static const String _readerKey = 'reader.settings.v1';
  static const String _appKey = 'app.settings.v1';

  final StreamController<ReaderSettings> _readerController =
      StreamController<ReaderSettings>.broadcast();
  final StreamController<AppSettings> _appController =
      StreamController<AppSettings>.broadcast();

  ReaderSettings? _readerCache;
  AppSettings? _appCache;

  Stream<ReaderSettings> watchReader() async* {
    yield readReader();
    yield* _readerController.stream;
  }

  Stream<AppSettings> watchApp() async* {
    yield readApp();
    yield* _appController.stream;
  }

  ReaderSettings readReader() {
    if (_readerCache != null) return _readerCache!;
    final raw = _prefs.getString(_readerKey);
    if (raw == null) {
      _readerCache = const ReaderSettings();
      return _readerCache!;
    }
    try {
      _readerCache = ReaderSettings.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      _readerCache = const ReaderSettings();
    }
    return _readerCache!;
  }

  Future<void> writeReader(ReaderSettings settings) async {
    _readerCache = settings;
    await _prefs.setString(_readerKey, jsonEncode(settings.toJson()));
    _readerController.add(settings);
  }

  AppSettings readApp() {
    if (_appCache != null) return _appCache!;
    final raw = _prefs.getString(_appKey);
    if (raw == null) {
      _appCache = const AppSettings();
      return _appCache!;
    }
    try {
      _appCache = AppSettings.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      _appCache = const AppSettings();
    }
    return _appCache!;
  }

  Future<void> writeApp(AppSettings settings) async {
    _appCache = settings;
    await _prefs.setString(_appKey, jsonEncode(settings.toJson()));
    _appController.add(settings);
  }

  Future<void> dispose() async {
    await _readerController.close();
    await _appController.close();
  }
}
