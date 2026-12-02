import 'package:material_ui/material_ui.dart';

import '../../../design/tokens.dart';

/// 段落选择结果（长按进入「按段选择」模式）。
class ParagraphSelection {
  const ParagraphSelection({
    required this.blockIndex,
    required this.text,
    required this.rect,
  });

  final int blockIndex;
  final String text;
  final Rect rect;
}

/// 划线/笔记操作条。
class SelectionActionBar extends StatelessWidget {
  const SelectionActionBar({
    super.key,
    required this.palette,
    required this.onHighlight,
    required this.onCopy,
    required this.onNote,
    required this.onDismiss,
  });

  final ReaderThemePalette palette;
  final VoidCallback onHighlight;
  final VoidCallback onCopy;
  final VoidCallback onNote;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: palette.menuBackground,
      elevation: 6,
      borderRadius: BorderRadius.circular(AppTokens.radiusReaderControl),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Action(
              icon: Icons.border_color_outlined,
              label: '划线',
              palette: palette,
              onTap: onHighlight,
            ),
            _Action(
              icon: Icons.copy,
              label: '复制',
              palette: palette,
              onTap: onCopy,
            ),
            _Action(
              icon: Icons.edit_note,
              label: '笔记',
              palette: palette,
              onTap: onNote,
            ),
            _Action(
              icon: Icons.close,
              label: '取消',
              palette: palette,
              onTap: onDismiss,
            ),
          ],
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.label,
    required this.palette,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final ReaderThemePalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTokens.radiusReaderControl),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: palette.text),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(fontSize: 10, color: palette.text),
            ),
          ],
        ),
      ),
    );
  }
}
