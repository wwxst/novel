import 'package:material_ui/material_ui.dart';

import '../../../design/tokens.dart';
import '../../../domain/models/chapter.dart';

/// 目录面板：正序/倒序、当前章高亮、书签/进度标记。
class CatalogSheet extends StatefulWidget {
  const CatalogSheet({
    super.key,
    required this.palette,
    required this.catalog,
    required this.currentChapterIndex,
    required this.onSelect,
    required this.onClose,
  });

  final ReaderThemePalette palette;
  final Catalog catalog;
  final int currentChapterIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onClose;

  @override
  State<CatalogSheet> createState() => _CatalogSheetState();
}

class _CatalogSheetState extends State<CatalogSheet> {
  bool _reversed = false;

  @override
  Widget build(BuildContext context) {
    final chapters = _reversed
        ? widget.catalog.chapters.reversed.toList()
        : widget.catalog.chapters;
    return Positioned.fill(
      child: Material(
        color: Colors.black.withValues(alpha: 0.35),
        child: GestureDetector(
          onTap: widget.onClose,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: GestureDetector(
              onTap: () {},
              child: Container(
                height: MediaQuery.sizeOf(context).height * 0.72,
                decoration: BoxDecoration(
                  color: widget.palette.menuBackground,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppTokens.radiusSheet),
                  ),
                ),
                child: Column(
                  children: [
                    SizedBox(
                      height: 52,
                      child: Row(
                        children: [
                          const SizedBox(width: AppTokens.space16),
                          Text(
                            '目录',
                            style: TextStyle(
                              color: widget.palette.text,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: () => setState(() => _reversed = !_reversed),
                            icon: Icon(
                              Icons.swap_vert,
                              size: 18,
                              color: widget.palette.textSecondary,
                            ),
                            label: Text(
                              _reversed ? '倒序' : '正序',
                              style: TextStyle(
                                color: widget.palette.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: widget.onClose,
                            icon: Icon(
                              Icons.close,
                              color: widget.palette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(
                      height: 0.5,
                      color: widget.palette.textSecondary.withValues(alpha: 0.2),
                    ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: chapters.length,
                        itemBuilder: (context, index) {
                          final chapter = chapters[index];
                          final selected =
                              chapter.chapterIndex == widget.currentChapterIndex;
                          return InkWell(
                            onTap: () => widget.onSelect(chapter.chapterIndex),
                            child: Container(
                              height: AppTokens.catalogItemHeight,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppTokens.space16,
                              ),
                              alignment: Alignment.centerLeft,
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      chapter.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: selected
                                            ? widget.palette.highlight
                                            : widget.palette.text,
                                        fontSize: 15,
                                        fontWeight: selected
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                  if (chapter.wordCount > 0)
                                    Text(
                                      '${chapter.wordCount} 字',
                                      style: TextStyle(
                                        color: widget.palette.textSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
