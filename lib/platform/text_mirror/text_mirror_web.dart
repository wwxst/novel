import 'dart:ui_web' as ui_web;
import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

/// Web 端 DOM 文本镜像。
///
/// 在 Flutter 画布上叠加一个绝对定位的 `<div>`，内容是整章纯文本：
/// - `color: transparent`：视觉不可见，但文本可被浏览器查找与选择；
/// - `user-select: text`：允许选择/复制；
/// - `pointer-events: none`：不拦截 Flutter 的手势（翻页/菜单）。
///
/// 已知限制（见 docs/12-implementation-status.md）：
/// - 镜像按整章顺序排列，未逐行对齐 canvas 坐标；
/// - 跨页查找会命中文本，但不会滚动到对应 canvas 页。
const String _viewType = 'novel-text-mirror';

String? registerViewType() {
  if (_registered) return _viewType;
  // 平台视图用「不可见」模式：Flutter 负责布局，DOM 只提供文本语义。
  ui_web.platformViewRegistry.registerViewFactory(
    _viewType,
    (int viewId) => _createElement(viewId),
    isVisible: false,
  );
  _registered = true;
  return _viewType;
}

bool _registered = false;

web.HTMLDivElement _createElement(int viewId) {
  return web.HTMLDivElement()
    ..id = 'novel-mirror-$viewId'
    ..style.position = 'absolute'
    ..style.left = '0'
    ..style.top = '0'
    ..style.width = '100%'
    ..style.height = '100%'
    ..style.overflow = 'auto'
    ..style.color = 'transparent'
    ..style.background = 'transparent'
    ..style.userSelect = 'text'
    ..style.pointerEvents = 'none'
    ..style.whiteSpace = 'pre-wrap'
    ..style.wordBreak = 'break-all'
    ..setAttribute('aria-hidden', 'false')
    ..setAttribute('role', 'article');
}

void _updateMirror(int viewId, String text, double fontSize, double lineHeight) {
  final element = web.document.getElementById('novel-mirror-$viewId');
  if (element == null) return;
  final div = element as web.HTMLDivElement;
  if (div.textContent != text) {
    div.textContent = text;
  }
  div.style.fontSize = '${fontSize}px';
  div.style.lineHeight = '$lineHeight';
}

/// 构造平台视图（HtmlElementView），并在创建后写入文本。
Widget buildMirror({
  required String viewType,
  required String text,
  required double fontSize,
  required double lineHeight,
  required Color color,
}) {
  return _MirrorView(
    viewType: viewType,
    text: text,
    fontSize: fontSize,
    lineHeight: lineHeight,
  );
}

class _MirrorView extends StatefulWidget {
  const _MirrorView({
    required this.viewType,
    required this.text,
    required this.fontSize,
    required this.lineHeight,
  });

  final String viewType;
  final String text;
  final double fontSize;
  final double lineHeight;

  @override
  State<_MirrorView> createState() => _MirrorViewState();
}

class _MirrorViewState extends State<_MirrorView> {
  int? _viewId;

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(
      viewType: widget.viewType,
      onPlatformViewCreated: (id) {
        _viewId = id;
        // 平台视图创建回调早于 DOM 挂载，延后一帧写入文本。
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _updateMirror(id, widget.text, widget.fontSize, widget.lineHeight);
        });
      },
    );
  }

  @override
  void didUpdateWidget(covariant _MirrorView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final id = _viewId;
    if (id == null) return;
    if (oldWidget.text != widget.text) {
      _updateMirror(id, widget.text, widget.fontSize, widget.lineHeight);
    }
  }
}
