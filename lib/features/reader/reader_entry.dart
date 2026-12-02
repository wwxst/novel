import 'package:material_ui/material_ui.dart';

import '../../features/reader/reader_screen.dart';

/// 阅读器入口：把路由参数转换为 ReaderScreen。
class ReaderEntry extends StatelessWidget {
  const ReaderEntry({super.key, required this.bookId, this.chapterId});

  final String bookId;
  final String? chapterId;

  @override
  Widget build(BuildContext context) {
    return ReaderScreen(bookId: bookId, initialChapterId: chapterId);
  }
}
