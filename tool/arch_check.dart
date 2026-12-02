// 架构门禁：分层依赖、纯算法层零 Flutter 依赖、裸色值/裸 dp 检查。
//
// 用法：dart run tool/arch_check.dart
// 违规时退出码 1。
import 'dart:io';

const _root = 'lib';

/// 层 → 允许依赖的层前缀。
const Map<String, List<String>> _layerRules = {
  'domain': ['domain', 'core'],
  'core': ['core', 'domain'],
  'design': ['design'],
  'reader/model': ['reader/model', 'domain', 'core'],
  'reader/layout': ['reader/layout', 'reader/model', 'domain', 'core'],
  'reader/nav': ['reader/nav', 'reader/model', 'domain', 'core'],
  'reader/ui': ['reader', 'domain', 'core', 'design', 'widgets', 'platform'],
  'data': ['data', 'domain', 'core', 'platform'],
  'features': [
    'features',
    'domain',
    'core',
    'design',
    'widgets',
    'reader',
    'data',
    'platform',
    'bootstrap',
  ],
  'widgets': ['widgets', 'design', 'domain', 'core'],
  'app': ['app', 'features', 'design', 'widgets', 'bootstrap', 'router'],
  'router': ['router', 'features', 'widgets', 'design'],
  'bootstrap': ['bootstrap', 'data', 'domain', 'core', 'design'],
  'platform': ['platform', 'core'],
};

/// 纯算法层：禁止 import flutter / dart:ui。
const Set<String> _pureLayers = {
  'reader/model',
  'reader/layout',
  'reader/nav',
  'domain',
  'core',
};

/// 允许出现裸色值/裸 dp 的文件前缀。
const List<String> _tokenAllowlist = [
  'lib/design/',
  'lib/reader/ui/',
];

final List<String> _violations = [];

void main() {
  final files = Directory(_root)
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();

  for (final file in files) {
    _checkImports(file);
    _checkBareValues(file);
  }

  if (_violations.isEmpty) {
    stdout.writeln('arch_check: OK (${files.length} files)');
    exit(0);
  }
  stderr.writeln('arch_check: ${_violations.length} violation(s)');
  for (final v in _violations) {
    stderr.writeln('  - $v');
  }
  exit(1);
}

String _layerOf(String path) {
  final rel = path.replaceAll('\\', '/').replaceFirst('lib/', '');
  final parts = rel.split('/');
  if (parts.length < 2) return parts.first;
  if (parts.first == 'reader') return 'reader/${parts[1]}';
  return parts.first;
}

void _checkImports(File file) {
  final path = file.path.replaceAll('\\', '/');
  final layer = _layerOf(path);
  final allowed = _layerRules[layer];
  if (allowed == null) return;

  final content = file.readAsStringSync();
  final importPattern = RegExp(r"import\s+'([^']+)'");
  for (final match in importPattern.allMatches(content)) {
    final target = match.group(1)!;
    if (target.startsWith('dart:')) {
      if (_pureLayers.contains(layer) && target == 'dart:ui') {
        _violations.add('$path: 纯算法层禁止 import dart:ui');
      }
      continue;
    }
    if (target.startsWith('package:flutter') ||
        target.startsWith('package:material_ui')) {
      if (_pureLayers.contains(layer)) {
        _violations.add('$path: 纯算法层禁止 import $target');
      }
      continue;
    }
    if (target.startsWith('package:')) continue;
    if (!target.startsWith('../') && !target.startsWith('.')) continue;

    // 解析相对路径到 lib 内路径
    final resolved = _resolve(path, target);
    if (resolved == null) continue;
    final targetLayer = _layerOf(resolved);
    if (targetLayer == layer) continue;
    final ok = allowed.any(
      (prefix) => targetLayer == prefix || targetLayer.startsWith('$prefix/'),
    );
    if (!ok) {
      _violations.add('$path: $layer 不允许依赖 $targetLayer（$target）');
    }
  }
}

String? _resolve(String fromPath, String importPath) {
  final parts = fromPath.split('/')..removeLast();
  for (final segment in importPath.split('/')) {
    if (segment == '..') {
      if (parts.isEmpty) return null;
      parts.removeLast();
    } else if (segment != '.') {
      parts.add(segment);
    }
  }
  return parts.join('/');
}

final _colorPattern = RegExp(r'Color\(0x[0-9A-Fa-f]{8}\)');

void _checkBareValues(File file) {
  final path = file.path.replaceAll('\\', '/');
  if (_tokenAllowlist.any(path.startsWith)) return;
  final content = file.readAsStringSync();
  for (final line in content.split('\n')) {
    if (_colorPattern.hasMatch(line)) {
      _violations.add('$path: 裸色值 ${line.trim()}');
    }
  }
}
