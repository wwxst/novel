/// CJK 字符分类与避头尾禁则（纯 Dart）。
///
/// 与 Android 参考工程 `CjkChars` 保持同一字符集；用于断行时的标点禁则处理。
library;

/// 行首禁止出现的字符（避头）。
const Set<String> lineStartForbidden = {
  '，', '。', '、', '；', '：', '！', '？', '）', '》', '」', '』', '】', '〕', '｝',
  '%', '‰', '”', '’', '…', '·',
};

/// 行尾禁止出现的字符（避尾）。
const Set<String> lineEndForbidden = {
  '（', '《', '「', '『', '【', '〔', '｛', '“', '‘',
};

/// 是否全角/宽字符。
bool isFullWidth(int rune) {
  return (rune >= 0x1100 && rune <= 0x115F) ||
      (rune >= 0x2E80 && rune <= 0x303E) ||
      (rune >= 0x3041 && rune <= 0x33FF) ||
      (rune >= 0x3400 && rune <= 0x4DBF) ||
      (rune >= 0x4E00 && rune <= 0x9FFF) ||
      (rune >= 0xA000 && rune <= 0xA4CF) ||
      (rune >= 0xAC00 && rune <= 0xD7A3) ||
      (rune >= 0xF900 && rune <= 0xFAFF) ||
      (rune >= 0xFE30 && rune <= 0xFE4F) ||
      (rune >= 0xFF00 && rune <= 0xFF60) ||
      (rune >= 0xFFE0 && rune <= 0xFFE6);
}

bool forbidsLineStart(String ch) => lineStartForbidden.contains(ch);

bool forbidsLineEnd(String ch) => lineEndForbidden.contains(ch);

/// 连续 ASCII 可见字符（字母/数字/连字符/撇号）视为一个不可拆的「西文词」。
bool isAsciiWordChar(int codeUnit) {
  if (codeUnit < 0x21 || codeUnit > 0x7E) return false;
  if (codeUnit >= 0x30 && codeUnit <= 0x39) return true; // 0-9
  if (codeUnit >= 0x41 && codeUnit <= 0x5A) return true; // A-Z
  if (codeUnit >= 0x61 && codeUnit <= 0x7A) return true; // a-z
  return codeUnit == 0x2D || codeUnit == 0x27; // - '
}
