import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';

import '../../../domain/models/chapter.dart';

/// TTS 听书控制器（系统 TTS 引擎）。
///
/// 平台不支持时 [init] 返回 false，UI 必须明确提示，不得静默失败。
class TtsController {
  final FlutterTts _tts = FlutterTts();
  bool _ready = false;
  bool _speaking = false;

  bool get isSpeaking => _speaking;

  Future<bool> init() async {
    try {
      await _tts.setLanguage('zh-CN');
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      _ready = true;
      return true;
    } catch (_) {
      _ready = false;
      return false;
    }
  }

  /// 按块朗读；[onBlock] 在每块开始时回调，[onComplete] 在整章读完时回调。
  Future<void> speakChapter(
    ChapterContent chapter, {
    int startBlock = 0,
    void Function(int blockIndex)? onBlock,
    void Function()? onComplete,
    void Function(String message)? onError,
  }) async {
    if (!_ready) return;
    _speaking = true;
    Object? failure;
    for (var i = startBlock; i < chapter.blocks.length; i++) {
      if (!_speaking) return;
      final block = chapter.blocks[i];
      if (block.kind == BlockKind.image || block.text.trim().isEmpty) continue;
      onBlock?.call(i);
      final completer = Completer<void>();
      _tts.setCompletionHandler(() {
        if (!completer.isCompleted) completer.complete();
      });
      _tts.setCancelHandler(() {
        if (!completer.isCompleted) completer.complete();
      });
      // 合成失败（如设备缺少离线语音包、引擎需联网）必须结束等待，
      // 否则 UI 会停在"朗读中"但永远没有声音。
      _tts.setErrorHandler((message) {
        failure = message ?? '语音合成失败';
        if (!completer.isCompleted) completer.complete();
      });
      try {
        await _tts.speak(block.text);
      } catch (e) {
        failure = e;
      }
      await completer.future;
      if (failure != null) break;
    }
    _speaking = false;
    if (failure != null) {
      await _tts.stop();
      onError?.call('$failure');
      return;
    }
    onComplete?.call();
  }

  Future<void> pause() async {
    await _tts.pause();
  }

  Future<void> stop() async {
    _speaking = false;
    await _tts.stop();
  }
}
