import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';
import '../domain/models/book.dart';

/// 书籍封面：使用主色 + 书名占位（仓库不包含第三方封面素材）。
class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    required this.name,
    required this.colorHex,
    this.width = 64,
    this.height = 88,
    this.radius = AppTokens.radiusCover,
  });

  BookCover.forBook(
    Book book, {
    super.key,
    this.width = 64,
    this.height = 88,
    this.radius = AppTokens.radiusCover,
  })  : name = book.name,
        colorHex = book.colorDominate;

  final String name;
  final String colorHex;
  final double width;
  final double height;
  final double radius;

  static Color parseColor(String hex) {
    var value = hex.replaceFirst('#', '');
    if (value.length == 6) value = 'FF$value';
    final parsed = int.tryParse(value, radix: 16);
    return parsed == null ? AppTokens.textSecondary : Color(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final base = parseColor(colorHex);
    final isDark = base.computeLuminance() < 0.5;
    final fontSize = width.isFinite ? width * 0.17 : 12.0;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            base,
            Color.lerp(base, Colors.black, 0.25) ?? base,
          ],
        ),
      ),
      padding: EdgeInsets.all(width.isFinite ? width * 0.09 : 6),
      alignment: Alignment.center,
      child: Text(
        name,
        maxLines: 3,
        textAlign: TextAlign.center,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: isDark ? Colors.white : Colors.black87,
          fontSize: fontSize.clamp(9.0, 20.0),
          height: 1.25,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
