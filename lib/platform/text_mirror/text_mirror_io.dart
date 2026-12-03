import 'package:material_ui/material_ui.dart';

/// 非 Web：不需要 DOM 镜像（系统选择已可用）。
String? registerViewType() => null;

Widget? buildMirror({
  required String viewType,
  required String text,
  required double fontSize,
  required double lineHeight,
  required Color color,
}) =>
    null;
