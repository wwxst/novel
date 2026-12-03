import 'package:material_ui/material_ui.dart';

import 'text_mirror_io.dart'
    if (dart.library.js_interop) 'text_mirror_web.dart' as impl;

/// 注册整章 DOM 文本镜像（Web）。
///
/// CanvasKit 把正文画在 canvas 上，DOM 中没有文字，导致浏览器 Ctrl+F、
/// 系统选择/复制、读屏都拿不到正文。Web 端在画布上叠一层**透明但可选中的
/// 真实 DOM 文本**（pointer-events: none，不拦截手势），让查找/选择/读屏可用。
///
/// 非 Web 平台为空实现（原生系统选择已覆盖）。
///
/// 返回 viewType；非 Web 返回 null。
String? registerTextMirrorView() => impl.registerViewType();

/// 构造镜像视图；[text] 为整章纯文本。
Widget? buildTextMirrorView({
  required String? viewType,
  required String text,
  required double fontSize,
  required double lineHeight,
  required Color color,
}) {
  if (viewType == null) return null;
  return impl.buildMirror(
    viewType: viewType,
    text: text,
    fontSize: fontSize,
    lineHeight: lineHeight,
    color: color,
  );
}
