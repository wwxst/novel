import 'package:material_ui/material_ui.dart';

import '../../../design/tokens.dart';
import '../../../domain/models/reader_settings.dart';

/// 阅读器菜单：顶部（返回/书签/评论/TTS）+ 底部（目录/夜间/设置/章节切换）。
class ReaderMenu extends StatelessWidget {
  const ReaderMenu({
    super.key,
    required this.palette,
    required this.settings,
    required this.chapterTitle,
    required this.pageIndex,
    required this.pageCount,
    required this.bookProgress,
    required this.onClose,
    required this.onOpenCatalog,
    required this.onOpenSettings,
    required this.onOpenComments,
    required this.onToggleNight,
    required this.onPrevChapter,
    required this.onNextChapter,
    required this.onBookmark,
    required this.onToggleTts,
    required this.ttsActive,
    required this.onToggleAutoRead,
    required this.autoReadActive,
  });

  final ReaderThemePalette palette;
  final ReaderSettings settings;
  final String chapterTitle;
  final int pageIndex;
  final int pageCount;
  final double bookProgress;
  final VoidCallback onClose;
  final VoidCallback onOpenCatalog;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenComments;
  final VoidCallback onToggleNight;
  final VoidCallback onPrevChapter;
  final VoidCallback onNextChapter;
  final VoidCallback onToggleAutoRead;
  final bool autoReadActive;
  final VoidCallback onBookmark;
  final VoidCallback onToggleTts;
  final bool ttsActive;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: GestureDetector(
        onTap: onClose,
        behavior: HitTestBehavior.opaque,
        child: Column(
          children: [
            _TopBar(
              palette: palette,
              chapterTitle: chapterTitle,
              onBack: onClose,
              onBookmark: onBookmark,
              onComments: onOpenComments,
              onTts: onToggleTts,
              ttsActive: ttsActive,
            ),
            const Spacer(),
            _BottomBar(
              palette: palette,
              settings: settings,
              pageIndex: pageIndex,
              pageCount: pageCount,
              bookProgress: bookProgress,
              onCatalog: onOpenCatalog,
              onSettings: onOpenSettings,
              onNight: onToggleNight,
              onPrevChapter: onPrevChapter,
              onNextChapter: onNextChapter,
              onToggleAutoRead: onToggleAutoRead,
              autoReadActive: autoReadActive,
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.palette,
    required this.chapterTitle,
    required this.onBack,
    required this.onBookmark,
    required this.onComments,
    required this.onTts,
    required this.ttsActive,
  });

  final ReaderThemePalette palette;
  final String chapterTitle;
  final VoidCallback onBack;
  final VoidCallback onBookmark;
  final VoidCallback onComments;
  final VoidCallback onTts;
  final bool ttsActive;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: palette.menuBackground,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 52,
          child: Row(
            children: [
              IconButton(
                onPressed: onBack,
                icon: Icon(Icons.arrow_back_ios_new, color: palette.text, size: 20),
              ),
              Expanded(
                child: Text(
                  chapterTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: palette.text, fontSize: 15),
                ),
              ),
              _MenuIcon(
                icon: Icons.bookmark_border,
                color: palette.text,
                label: '书签',
                onTap: onBookmark,
              ),
              _MenuIcon(
                icon: Icons.chat_bubble_outline,
                color: palette.text,
                label: '评论',
                onTap: onComments,
              ),
              _MenuIcon(
                icon: ttsActive ? Icons.stop_circle_outlined : Icons.headphones,
                color: ttsActive ? palette.highlight : palette.text,
                label: '听书',
                onTap: onTts,
              ),
              const SizedBox(width: AppTokens.space8),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuIcon extends StatelessWidget {
  const _MenuIcon({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Icon(icon, color: color, size: 22),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.palette,
    required this.settings,
    required this.pageIndex,
    required this.pageCount,
    required this.bookProgress,
    required this.onCatalog,
    required this.onSettings,
    required this.onNight,
    required this.onPrevChapter,
    required this.onNextChapter,
    required this.onToggleAutoRead,
    required this.autoReadActive,
  });

  final ReaderThemePalette palette;
  final ReaderSettings settings;
  final int pageIndex;
  final int pageCount;
  final double bookProgress;
  final VoidCallback onCatalog;
  final VoidCallback onSettings;
  final VoidCallback onNight;
  final VoidCallback onPrevChapter;
  final VoidCallback onNextChapter;
  final VoidCallback onToggleAutoRead;
  final bool autoReadActive;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: palette.menuBackground,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: AppTokens.readerMenuProgressHeight,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.space16,
                ),
                child: Row(
                  children: [
                    _ChapterButton(
                      label: '上一章',
                      palette: palette,
                      onTap: onPrevChapter,
                    ),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${(bookProgress * 100).toStringAsFixed(1)}%',
                            style: TextStyle(
                              color: palette.text,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${pageIndex + 1} / $pageCount',
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _ChapterButton(
                      label: '下一章',
                      palette: palette,
                      onTap: onNextChapter,
                    ),
                  ],
                ),
              ),
            ),
            Divider(height: 0.5, color: palette.textSecondary.withValues(alpha: 0.2)),
            SizedBox(
              height: AppTokens.toolBarHeight + 8,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _BottomAction(
                    icon: Icons.menu_book_outlined,
                    label: '目录',
                    palette: palette,
                    onTap: onCatalog,
                  ),
                  _BottomAction(
                    icon: settings.isNightTheme
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                    label: settings.isNightTheme ? '日间' : '夜间',
                    palette: palette,
                    onTap: onNight,
                  ),
                  _BottomAction(
                    icon: Icons.settings_outlined,
                    label: '设置',
                    palette: palette,
                    onTap: onSettings,
                  ),
                  _BottomAction(
                    icon: Icons.play_circle_outline,
                    label: '自动阅读',
                    palette: palette,
                    onTap: onToggleAutoRead,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChapterButton extends StatelessWidget {
  const _ChapterButton({
    required this.label,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final ReaderThemePalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: palette.text,
        backgroundColor: palette.controlBackground.withValues(alpha: 0.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusReaderControl),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      ),
      child: Text(label, style: const TextStyle(fontSize: 12)),
    );
  }
}

class _BottomAction extends StatelessWidget {
  const _BottomAction({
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
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: palette.text, size: 22),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(color: palette.text, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}
