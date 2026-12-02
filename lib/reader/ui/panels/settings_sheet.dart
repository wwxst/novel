import 'package:material_ui/material_ui.dart';

import '../../../design/tokens.dart';
import '../../../domain/models/reader_settings.dart';
import '../../../reader/layout/reader_layout_spec.dart';

/// 阅读设置面板（主面板 + 「更多」二级面板）。
class SettingsSheet extends StatelessWidget {
  const SettingsSheet({
    super.key,
    required this.palette,
    required this.settings,
    required this.onClose,
    required this.onChanged,
    required this.onOpenMore,
  });

  final ReaderThemePalette palette;
  final ReaderSettings settings;
  final VoidCallback onClose;
  final Future<void> Function(ReaderSettings) onChanged;
  final VoidCallback onOpenMore;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Material(
        color: Colors.black.withValues(alpha: 0.35),
        child: GestureDetector(
          onTap: onClose,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: GestureDetector(
              onTap: () {},
              child: Container(
                decoration: BoxDecoration(
                  color: palette.menuBackground,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppTokens.radiusSheet),
                  ),
                ),
                padding: const EdgeInsets.only(bottom: AppTokens.space16),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _Header(palette: palette, title: '设置', onClose: onClose),
                      _FontSizeRow(
                        palette: palette,
                        value: settings.fontSizeDp,
                        onChanged: (v) =>
                            onChanged(settings.copyWith(fontSizeDp: v)),
                      ),
                      _LineSpacingRow(
                        palette: palette,
                        value: settings.lineSpacingMode,
                        onChanged: (v) =>
                            onChanged(settings.copyWith(lineSpacingMode: v)),
                      ),
                      _MarginRow(
                        palette: palette,
                        value: settings.pageMarginMode,
                        onChanged: (v) =>
                            onChanged(settings.copyWith(pageMarginMode: v)),
                      ),
                      _ThemeRow(
                        palette: palette,
                        value: settings.themeId,
                        onChanged: (v) =>
                            onChanged(settings.copyWith(themeId: v)),
                      ),
                      _PageTurnRow(
                        palette: palette,
                        value: settings.pageTurnMode,
                        onChanged: (v) =>
                            onChanged(settings.copyWith(pageTurnMode: v)),
                      ),
                      _SwitchRow(
                        palette: palette,
                        label: '两端对齐',
                        value: settings.justify,
                        onChanged: (v) =>
                            onChanged(settings.copyWith(justify: v)),
                      ),
                      _FontRow(
                        palette: palette,
                        value: settings.fontName,
                        onChanged: (v) =>
                            onChanged(settings.copyWith(fontName: v)),
                      ),
                      _SwitchRow(
                        palette: palette,
                        label: '分区翻页',
                        value: settings.tapZoneMode == 1,
                        onChanged: (v) => onChanged(
                          settings.copyWith(tapZoneMode: v ? 1 : 0),
                        ),
                      ),
                      _SwitchRow(
                        palette: palette,
                        label: '屏幕常亮',
                        value: settings.keepScreenOn,
                        onChanged: (v) =>
                            onChanged(settings.copyWith(keepScreenOn: v)),
                      ),
                      _MoreRow(palette: palette, onTap: onOpenMore),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.palette,
    required this.title,
    required this.onClose,
  });

  final ReaderThemePalette palette;
  final String title;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          const SizedBox(width: AppTokens.space16),
          Text(
            title,
            style: TextStyle(
              color: palette.text,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: onClose,
            icon: Icon(Icons.close, color: palette.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _RowLabel extends StatelessWidget {
  const _RowLabel({required this.palette, required this.text});
  final ReaderThemePalette palette;
  final String text;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      child: Text(
        text,
        style: TextStyle(color: palette.textSecondary, fontSize: 13),
      ),
    );
  }
}

class _FontSizeRow extends StatelessWidget {
  const _FontSizeRow({
    required this.palette,
    required this.value,
    required this.onChanged,
  });

  final ReaderThemePalette palette;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final steps = ReaderTypography.fontSizeStepsDp;
    final index = steps.indexOf(value).clamp(0, steps.length - 1);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.space16,
        vertical: AppTokens.space8,
      ),
      child: Row(
        children: [
          _RowLabel(palette: palette, text: '字号'),
          IconButton(
            onPressed: index > 0 ? () => onChanged(steps[index - 1]) : null,
            icon: Icon(Icons.text_decrease, color: palette.text),
          ),
          Expanded(
            child: Center(
              child: Text(
                '$value',
                style: TextStyle(
                  color: palette.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: index < steps.length - 1
                ? () => onChanged(steps[index + 1])
                : null,
            icon: Icon(Icons.text_increase, color: palette.text),
          ),
        ],
      ),
    );
  }
}

class _LineSpacingRow extends StatelessWidget {
  const _LineSpacingRow({
    required this.palette,
    required this.value,
    required this.onChanged,
  });

  final ReaderThemePalette palette;
  final int value;
  final ValueChanged<int> onChanged;

  static const List<int> modes = [-1, 0, 1, 2];
  static const List<String> labels = ['紧凑', '较紧', '适中', '宽松'];

  @override
  Widget build(BuildContext context) {
    return _SegmentedRow(
      palette: palette,
      label: '行距',
      options: labels,
      selectedIndex: modes.indexOf(value).clamp(0, 3),
      onSelect: (i) => onChanged(modes[i]),
    );
  }
}

class _MarginRow extends StatelessWidget {
  const _MarginRow({
    required this.palette,
    required this.value,
    required this.onChanged,
  });

  final ReaderThemePalette palette;
  final int value;
  final ValueChanged<int> onChanged;

  static const List<String> labels = ['小', '适中', '较大', '大', '智能'];

  @override
  Widget build(BuildContext context) {
    return _SegmentedRow(
      palette: palette,
      label: '边距',
      options: labels,
      selectedIndex: value.clamp(0, 4),
      onSelect: onChanged,
    );
  }
}

class _PageTurnRow extends StatelessWidget {
  const _PageTurnRow({
    required this.palette,
    required this.value,
    required this.onChanged,
  });

  final ReaderThemePalette palette;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return _SegmentedRow(
      palette: palette,
      label: '翻页',
      options: PageTurnMode.values.map((m) => m.label).toList(),
      selectedIndex: (value - 1).clamp(0, 4),
      onSelect: (i) => onChanged(i + 1),
    );
  }
}

class _SegmentedRow extends StatelessWidget {
  const _SegmentedRow({
    required this.palette,
    required this.label,
    required this.options,
    required this.selectedIndex,
    required this.onSelect,
  });

  final ReaderThemePalette palette;
  final String label;
  final List<String> options;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.space16,
        vertical: AppTokens.space8,
      ),
      child: Row(
        children: [
          _RowLabel(palette: palette, text: label),
          Expanded(
            child: Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space4,
              children: [
                for (var i = 0; i < options.length; i++)
                  _Chip(
                    palette: palette,
                    label: options[i],
                    selected: i == selectedIndex,
                    onTap: () => onSelect(i),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.palette,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final ReaderThemePalette palette;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTokens.radiusReaderControl),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? palette.highlight.withValues(alpha: 0.16)
              : palette.controlBackground.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(AppTokens.radiusReaderControl),
          border: Border.all(
            color: selected ? palette.highlight : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? palette.highlight : palette.text,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _FontRow extends StatelessWidget {
  const _FontRow({
    required this.palette,
    required this.value,
    required this.onChanged,
  });

  final ReaderThemePalette palette;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final fonts = <({String key, String label})>[
      (key: 'NotoSansSC', label: '思源黑体'),
      (key: '', label: '系统字体'),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.space16,
        vertical: AppTokens.space8,
      ),
      child: Row(
        children: [
          _RowLabel(palette: palette, text: '字体'),
          Expanded(
            child: Wrap(
              spacing: AppTokens.space8,
              children: [
                for (final font in fonts)
                  _Chip(
                    palette: palette,
                    label: font.label,
                    selected: font.key == value,
                    onTap: () => onChanged(font.key),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeRow extends StatelessWidget {
  const _ThemeRow({
    required this.palette,
    required this.value,
    required this.onChanged,
  });

  final ReaderThemePalette palette;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.space16,
        vertical: AppTokens.space8,
      ),
      child: Row(
        children: [
          _RowLabel(palette: palette, text: '颜色'),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final theme in ReaderThemes.palettes)
                  GestureDetector(
                    onTap: () => onChanged(theme.id),
                    child: Container(
                      width: AppTokens.readerThemeSwatch,
                      height: AppTokens.readerThemeSwatch,
                      decoration: BoxDecoration(
                        color: theme.background,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: theme.id == value
                              ? palette.highlight
                              : palette.textSecondary.withValues(alpha: 0.25),
                          width: theme.id == value ? 2 : 1,
                        ),
                      ),
                      child: theme.id == value
                          ? Icon(
                              Icons.check,
                              size: 16,
                              color: theme.text,
                            )
                          : null,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.palette,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final ReaderThemePalette palette;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.space16,
        vertical: AppTokens.space4,
      ),
      child: Row(
        children: [
          _RowLabel(palette: palette, text: label),
          const Spacer(),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: palette.highlight,
          ),
        ],
      ),
    );
  }
}

class _MoreRow extends StatelessWidget {
  const _MoreRow({required this.palette, required this.onTap});

  final ReaderThemePalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            const SizedBox(width: AppTokens.space16),
            Text(
              '更多',
              style: TextStyle(color: palette.text, fontSize: 14),
            ),
            const Spacer(),
            Icon(
              Icons.chevron_right,
              color: palette.textSecondary,
              size: 20,
            ),
            const SizedBox(width: AppTokens.space8),
          ],
        ),
      ),
    );
  }
}
