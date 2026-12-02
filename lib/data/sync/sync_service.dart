import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:sembast/sembast.dart';

import '../../domain/errors.dart';
import '../../domain/models/library.dart';
import '../db/app_database.dart';
import '../repositories/progress_repository.dart';
import '../repositories/shelf_repository.dart';

/// 账号与云同步服务。
///
/// 只在配置了后端地址时启用；未登录/未配置时 UI 必须显示「账号功能未开放」，
/// 不得伪造同步状态。冲突策略：书架 LWW（updatedAt），进度 LWW + 同设备单调不回退。
class SyncService {
  SyncService({
    required this.baseUrl,
    required this.db,
    required this.progressRepository,
    required this.shelfRepository,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final AppDatabase db;
  final ProgressRepository progressRepository;
  final ShelfRepository shelfRepository;
  final http.Client _client;

  String _token = '';
  String _deviceId = '';
  Timer? _timer;

  bool get isConfigured => baseUrl.isNotEmpty;
  bool get isLoggedIn => _token.isNotEmpty;

  void configure({required String token, required String deviceId}) {
    _token = token;
    _deviceId = deviceId;
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (_token.isNotEmpty) 'Authorization': 'Bearer $_token',
      };

  Future<dynamic> _request(
    String method,
    String path, [
    Object? body,
  ]) async {
    if (!isConfigured) {
      throw const DataError(
        DataErrorKind.unsupported,
        message: '后端未配置',
      );
    }
    final uri = Uri.parse('$baseUrl$path');
    try {
      final http.Response response;
      switch (method) {
        case 'POST':
          response = await _client
              .post(uri, headers: _headers, body: jsonEncode(body))
              .timeout(const Duration(seconds: 20));
        case 'PUT':
          response = await _client
              .put(uri, headers: _headers, body: jsonEncode(body))
              .timeout(const Duration(seconds: 20));
        default:
          response = await _client
              .get(uri, headers: _headers)
              .timeout(const Duration(seconds: 20));
      }
      if (response.statusCode == 401) {
        throw const DataError(DataErrorKind.unauthorized);
      }
      if (response.statusCode >= 400) {
        throw DataError(
          DataErrorKind.server,
          message: 'HTTP ${response.statusCode}: ${response.body}',
        );
      }
      if (response.body.isEmpty) return null;
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on DataError {
      rethrow;
    } catch (e) {
      throw DataError(DataErrorKind.network, message: path, cause: e);
    }
  }

  /// 匿名设备登录：服务端返回 token 与 deviceId。
  Future<({String token, String deviceId, String nickname})> loginAnonymous(
    String nickname,
  ) async {
    final raw = await _request('POST', '/api/v1/auth/anonymous', {
      'nickname': nickname,
    }) as Map<String, dynamic>;
    final token = raw['token'] as String;
    final deviceId = raw['device_id'] as String;
    configure(token: token, deviceId: deviceId);
    return (
      token: token,
      deviceId: deviceId,
      nickname: raw['nickname'] as String? ?? nickname,
    );
  }

  Future<void> logout() async {
    _token = '';
    _timer?.cancel();
  }

  /// 上传书架（全量 LWW）。
  Future<void> pushShelf() async {
    final items = await shelfRepository.shelf();
    await _request('PUT', '/api/v1/shelf', {
      'device_id': _deviceId,
      'items': items.map((e) => e.toJson()).toList(),
    });
  }

  /// 拉取云端书架并合并（LWW：lastReadTime 大者胜）。
  Future<int> pullShelf() async {
    final raw = await _request('GET', '/api/v1/shelf') as Map<String, dynamic>;
    final remote = ((raw['items'] as List?) ?? const [])
        .map((e) => BookshelfItem.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    final local = await shelfRepository.shelf();
    final localById = {for (final i in local) i.bookId: i};
    var merged = 0;
    for (final item in remote) {
      final mine = localById[item.bookId];
      if (mine == null || item.lastReadTime > mine.lastReadTime) {
        await AppDatabase.shelf
            .record(item.bookId)
            .put(db.db, item.toJson());
        merged++;
      }
    }
    return merged;
  }

  /// 上传进度。
  Future<void> pushProgress(ReadingProgress progress) async {
    await _request('PUT', '/api/v1/progress/${progress.bookId}', {
      'device_id': _deviceId,
      ...progress.toJson(),
    });
  }

  /// 拉取进度并合并（同设备单调不回退；跨设备 LWW）。
  Future<ReadingProgress?> pullProgress(String bookId) async {
    final raw = await _request('GET', '/api/v1/progress/$bookId');
    if (raw == null) return null;
    final remote = ReadingProgress.fromJson(raw as Map<String, dynamic>);
    final local = await progressRepository.load(bookId);
    if (local == null ||
        remote.msTimestamp > local.msTimestamp ||
        remote.deviceId == _deviceId) {
      await progressRepository.saveNow(remote);
      return remote;
    }
    return local;
  }

  /// 双向同步：先拉后推。
  Future<SyncReport> syncNow() async {
    final shelfMerged = await pullShelf();
    await pushShelf();
    final shelf = await shelfRepository.shelf();
    var progressPushed = 0;
    for (final item in shelf) {
      final progress = await progressRepository.load(item.bookId);
      if (progress != null) {
        await pushProgress(progress);
        progressPushed++;
      }
    }
    return SyncReport(shelfMerged: shelfMerged, progressPushed: progressPushed);
  }

  /// 周期同步（默认 5 分钟）。
  void startPeriodic([Duration interval = const Duration(minutes: 5)]) {
    _timer?.cancel();
    _timer = Timer.periodic(interval, (_) async {
      if (!isLoggedIn) return;
      try {
        await syncNow();
      } on DataError {
        // 同步失败不打断阅读，下次周期重试。
      }
    });
  }

  void stopPeriodic() {
    _timer?.cancel();
    _timer = null;
  }
}

class SyncReport {
  const SyncReport({required this.shelfMerged, required this.progressPushed});
  final int shelfMerged;
  final int progressPushed;
}
