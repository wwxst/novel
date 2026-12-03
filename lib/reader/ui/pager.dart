import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../design/tokens.dart';
import '../../domain/models/reader_settings.dart';
import '../layout/reader_paginator.dart';
import 'page_painter.dart';
import 'semantics_text.dart';

/// 翻页交互回调。
typedef PageTurnCallback = void Function(int delta);

/// 阅读器翻页视图。
///
/// 五种模式共用同一套页面绘制：
/// - [PageTurnMode.none]：直接换页；
/// - [PageTurnMode.cover]：旧页静止，新页从右侧滑入；
/// - [PageTurnMode.slide]：两页反向位移；
/// - [PageTurnMode.curl]：近似折角（裁剪 + 阴影）；
/// - [PageTurnMode.vertical]：纵向位移。
class ReaderPager extends StatefulWidget {
  const ReaderPager({
    super.key,
    required this.paginated,
    required this.pageIndex,
    required this.palette,
    required this.settings,
    required this.onTurn,
    this.highlights = const {},
    this.onLongPressLine,
  });

  final PaginatedChapter paginated;
  final int pageIndex;
  final ReaderThemePalette palette;
  final ReaderSettings settings;
  final PageTurnCallback onTurn;

  /// 长按某一行：用于划线/复制/笔记。
  /// 参数为（排版块下标, 行文本, 全局坐标, 行内起止字符偏移）。
  final void Function(
    int blockIndex,
    String text,
    Offset globalPosition,
    int charStart,
    int charEnd,
  )? onLongPressLine;
  final Map<int, List<({int start, int end})>> highlights;

  @override
  State<ReaderPager> createState() => _ReaderPagerState();
}

class _ReaderPagerState extends State<ReaderPager>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  int? _fromPage;
  int? _toPage;
  int _pendingDelta = 0;

  static const double _thresholdRatio = 0.18;
  static const double _velocityThreshold = 600;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && _pendingDelta != 0) {
        final delta = _pendingDelta;
        _pendingDelta = 0;
        _fromPage = null;
        _toPage = null;
        widget.onTurn(delta);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _animating => _controller.isAnimating;

  void _turn(int delta) {
    if (_animating) return;
    final pageCount = widget.paginated.pageCount;
    final target = widget.pageIndex + delta;
    // 章边界交给上层处理（上一章/下一章）。
    if (target < 0 || target >= pageCount) {
      widget.onTurn(delta);
      return;
    }
    final mode = widget.settings.turnMode;
    if (mode == PageTurnMode.none) {
      widget.onTurn(delta);
      return;
    }
    setState(() {
      _fromPage = widget.pageIndex;
      _toPage = target;
      _pendingDelta = delta;
    });
    _controller.forward(from: 0);
  }

  void _onTapUp(TapUpDetails details, Size size) {
    final mode = widget.settings.tapZoneMode;
    if (mode == 0) {
      _showMenu();
      return;
    }
    final x = details.localPosition.dx;
    if (x < size.width * 0.28) {
      _turn(-1);
    } else if (x > size.width * 0.72) {
      _turn(1);
    } else {
      _showMenu();
    }
  }

  void _handleLongPress(Offset local, Offset global) {
    final handler = widget.onLongPressLine;
    if (handler == null) return;
    // 命中检测：按行 top 与 pitch 判断落在哪一行。
    // 手势坐标是逻辑像素（dp），分页数据是物理像素（px），需换算。
    final page = widget.paginated.pages[widget.pageIndex];
    final spec = widget.paginated.spec;
    final y = local.dy * spec.density;
    for (var i = 0; i < page.lines.length; i++) {
      final top = page.topOf(i);
      if (y >= top && y < top + spec.linePitchPx) {
        final line = page.lines[i];
        final contentIndex =
            widget.paginated.contentBlockIndexOf(line.blockIndex);
        if (contentIndex == null) return;
        final text = widget
            .paginated.chapter.blocks[contentIndex].text
            .substring(line.charStart, line.charEnd);
        handler(line.blockIndex, text, global, line.charStart, line.charEnd);
        return;
      }
    }
  }

  void _showMenu() {
    widget.onTurn(0);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final pageCount = widget.paginated.pageCount;
    return LayoutBuilder(
      builder: (context, constraints) {
        // 视口尺寸必须与分页时使用的尺寸完全一致，否则页尾会溢出。
        final spec = widget.paginated.spec;
        // 宽度也按内容盒换算，避免父级（整屏）宽度导致画布尺寸不一致。
        final contentHeightDp = spec.contentHeightPx / spec.density;
        final contentWidthDp = spec.viewportWidthPx / spec.density;
        final viewSize = Size(
          contentWidthDp,
          contentHeightDp,
        );
        return Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: viewSize.width,
            height: viewSize.height,
            child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) => _onTapUp(details, viewSize),
          onLongPressStart: (details) =>
              _handleLongPress(details.localPosition, details.globalPosition),
          onHorizontalDragEnd: (details) {
            final v = details.primaryVelocity ?? 0;
            if (v < -_velocityThreshold) {
              _turn(1);
            } else if (v > _velocityThreshold) {
              _turn(-1);
            }
          },
          onHorizontalDragUpdate: (details) {
            if (_animating) return;
            if (details.primaryDelta == null) return;
            // 拖拽超过阈值直接翻页（简化实现，保留手感）。
            final threshold = viewSize.width * _thresholdRatio;
            if (details.primaryDelta!.abs() > threshold) {
              _turn(details.primaryDelta! < 0 ? 1 : -1);
            }
          },
          child: AnimatedBuilder(
            animation: _animation,
            builder: (context, _) {
              final t = _controller.isAnimating ? _animation.value : 0.0;
              return _buildPages(
                pageIndex: widget.pageIndex,
                pageCount: pageCount,
                progress: t,
                size: size,
                viewSize: viewSize,
              );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPages({
    required int pageIndex,
    required int pageCount,
    required double progress,
    required Size size,
    required Size viewSize,
  }) {
    final mode = widget.settings.turnMode;
    final from = _fromPage ?? pageIndex;
    final to = _toPage;
    final width = viewSize.width;
    final height = viewSize.height;

    Widget pageWidget(int index) {
      if (index < 0 || index >= pageCount) return const SizedBox.shrink();
      final page = widget.paginated.pages[index];
      final spec = widget.paginated.spec;
      return RepaintBoundary(
        child: Semantics(
          container: true,
          label: '第 ${index + 1} 页',
          value: pageSemanticsText(widget.paginated, page),
          child: SizedBox(
            width: spec.viewportWidthPx / spec.density,
            height: spec.contentHeightPx / spec.density,
            child: CustomPaint(
              painter: ReaderPagePainter(
                paginated: widget.paginated,
                page: page,
                palette: widget.palette,
                highlights: widget.highlights,
              ),
            ),
          ),
        ),
      );
    }

    if (to == null || !_controller.isAnimating) {
      return SizedBox.expand(child: pageWidget(pageIndex));
    }

    final delta = to - from;
    switch (mode) {
      case PageTurnMode.cover:
        return Stack(
          children: [
            SizedBox.expand(child: pageWidget(from)),
            Transform.translate(
              offset: Offset(width * (1 - progress) * (delta > 0 ? 1 : -1), 0),
              child: SizedBox.expand(child: pageWidget(to)),
            ),
          ],
        );
      case PageTurnMode.slide:
        return Stack(
          children: [
            Transform.translate(
              offset: Offset(-width * progress * (delta > 0 ? 1 : -1), 0),
              child: SizedBox.expand(child: pageWidget(from)),
            ),
            Transform.translate(
              offset: Offset(width * (1 - progress) * (delta > 0 ? 1 : -1), 0),
              child: SizedBox.expand(child: pageWidget(to)),
            ),
          ],
        );
      case PageTurnMode.vertical:
        return Stack(
          children: [
            Transform.translate(
              offset: Offset(0, -height * progress * (delta > 0 ? 1 : -1)),
              child: SizedBox.expand(child: pageWidget(from)),
            ),
            Transform.translate(
              offset: Offset(0, height * (1 - progress) * (delta > 0 ? 1 : -1)),
              child: SizedBox.expand(child: pageWidget(to)),
            ),
          ],
        );
      case PageTurnMode.curl:
        // 近似折角：下一页从右侧以斜切方式覆盖，边缘加阴影。
        final angle = (1 - progress) * math.pi / 2;
        return Stack(
          children: [
            SizedBox.expand(child: pageWidget(from)),
            Positioned.fill(
              child: ClipPath(
                clipper: _CurlClipper(progress: progress, delta: delta),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.18),
                        blurRadius: 16,
                      ),
                    ],
                  ),
                  child: SizedBox.expand(child: pageWidget(to)),
                ),
              ),
            ),
            if (progress < 1)
              Positioned(
                left: delta > 0 ? width * (1 - progress) - 18 : null,
                right: delta < 0 ? width * (1 - progress) - 18 : null,
                top: 0,
                bottom: 0,
                width: 18,
                child: Transform.rotate(
                  angle: angle * 0.08,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.black.withValues(alpha: 0.12),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      case PageTurnMode.none:
        return SizedBox.expand(child: pageWidget(to));
    }
  }
}

class _CurlClipper extends CustomClipper<Path> {
  _CurlClipper({required this.progress, required this.delta});

  final double progress;
  final int delta;

  @override
  Path getClip(Size size) {
    final path = Path();
    if (delta > 0) {
      final edge = size.width * (1 - progress);
      path.moveTo(edge, 0);
      path.lineTo(size.width, 0);
      path.lineTo(size.width, size.height);
      path.lineTo(edge + size.width * 0.08, size.height);
      path.close();
    } else {
      final edge = size.width * progress;
      path.moveTo(0, 0);
      path.lineTo(edge, 0);
      path.lineTo(edge - size.width * 0.08, size.height);
      path.lineTo(0, size.height);
      path.close();
    }
    return path;
  }

  @override
  bool shouldReclip(covariant _CurlClipper oldClipper) =>
      oldClipper.progress != progress || oldClipper.delta != delta;
}
