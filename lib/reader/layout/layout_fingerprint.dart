/// 排版参数指纹（纯 Dart，FNV-1a 同步实现，Web 无需 Web Crypto）。
///
/// 指纹只包含**影响断行/装页**的字段；主题色不进入指纹（换主题不重排）。
library;

/// FNV-1a 64 位（以 32 位双字模拟，取十六进制字符串）。
String fnv1a64Hex(String input) {
  // 64-bit FNV-1a，用两个 32 位半字模拟，避免 Dart Web 整数精度问题。
  const offsetBasisHigh = 0xcbf29ce4;
  const offsetBasisLow = 0x84222325;
  const primeHigh = 0x100;
  const primeLow = 0x000001b3;

  var hashHigh = offsetBasisHigh;
  var hashLow = offsetBasisLow;

  for (final codeUnit in input.codeUnits) {
    // XOR 低 8 位
    hashLow = (hashLow ^ (codeUnit & 0xFF)) & 0xFFFFFFFF;
    // 乘 0x100000001b3
    final lowProduct = hashLow * primeLow;
    final newLow = lowProduct & 0xFFFFFFFF;
    final carry = lowProduct ~/ 0x100000000;
    final highProduct = hashHigh * primeLow + hashLow * primeHigh + carry;
    hashHigh = highProduct & 0xFFFFFFFF;
    hashLow = newLow;
  }
  return hashHigh.toRadixString(16).padLeft(8, '0') +
      hashLow.toRadixString(16).padLeft(8, '0');
}

/// 排版指纹计算。
class LayoutFingerprint {
  const LayoutFingerprint._();

  static String compute({
    required int fontSizeDp,
    required String fontFamilyKey,
    required int lineSpacingMode,
    required int pageMarginMode,
    required int viewportWidthPx,
    required int viewportHeightPx,
    required double devicePixelRatio,
    required int titleBlockHeightPx,
    required bool justify,
    required int contentVersion,
  }) {
    final raw = '$fontSizeDp|$fontFamilyKey|$lineSpacingMode|$pageMarginMode|'
        '$viewportWidthPx|$viewportHeightPx|'
        '${devicePixelRatio.toStringAsFixed(4)}|'
        '$titleBlockHeightPx|$justify|$contentVersion';
    return fnv1a64Hex(raw);
  }
}
