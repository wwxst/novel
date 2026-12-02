import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:novel/reader/layout/cjk_text_breaker.dart';
import 'package:novel/reader/layout/position_restorer.dart';
import 'package:novel/reader/layout/reader_layout_spec.dart';
import 'package:novel/reader/layout/reader_paginator.dart';
import 'package:novel/domain/models/chapter.dart';

/// 金标：8 页 / 94 行 / 每页首行字数 [10,0,14,14,14,14,14,14]。
///
/// 该金标来自既有实现与原型的三方对拍（纯算法 / Flutter 真字体 / Web release）。
/// 本测试使用与参考设备一致的几何参数和假测量器（CJK=63px），
/// 验证 Dart 迁移后的分页结果与金标逐项一致。
void main() {
  late ChapterContent chapter;

  setUpAll(() {
    final file = File('test/fixtures/chapter_9101000000000000001.json');
    chapter = ChapterContent.fromJson(
      jsonDecode(file.readAsStringSync()) as Map<String, dynamic>,
    );
  });

  ReaderLayoutSpec spec() => ReaderLayoutSpec(
        fontSizeDp: 24,
        fontFamilyKey: 'noto_sans_sc',
        lineSpacingMode: 1,
        pageMarginMode: 1,
        viewportWidthPx: 1080,
        viewportHeightPx: 2400,
        density: 2.625,
        topInsetPx: ReaderTypography.topInsetPx(2.625),
        bottomInsetPx: ReaderTypography.bottomInsetPx(2.625),
      );

  test('几何参数与设计基线一致', () {
    final s = spec();
    expect(s.contentWidthPx, 954);
    expect(s.contentHeightPx, 2187);
    expect(s.linePitchPx, 138);
    expect(s.paragraphGapPx, 50);
    expect(s.firstLineIndentPx, 126);
    expect(s.titleBlockHeightPx, 186);
  });

  test('金标：8 页 / 94 行 / 每页首行字数', () {
    final paginator = ReaderPaginator(const FakeCharWidthMeasurer());
    final paginated = paginator.paginate(chapter, spec());

    expect(paginated.pageCount, 8);

    final totalLines = paginated.pages
        .where((p) => !p.isImagePage)
        .fold<int>(0, (sum, p) => sum + p.lines.length);
    expect(totalLines, 94);

    // 金标有两组数：每页行数 [10,0,14,14,14,14,14,14] 与每页首行字数
    // [13,0,13,4,8,5,15,13]（原型 README §4.1 三方对拍结果）。
    final linesPerPage = paginated.pages.map((p) => p.lines.length).toList();
    expect(linesPerPage, [10, 0, 14, 14, 14, 14, 14, 14]);

    final firstLineCharCounts = <int>[];
    for (final page in paginated.pages) {
      if (page.isImagePage || page.lines.isEmpty) {
        firstLineCharCounts.add(0);
      } else {
        firstLineCharCounts.add(page.lines.first.charCount);
      }
    }
    expect(firstLineCharCounts, [13, 0, 13, 4, 8, 5, 15, 13]);
  });

  test('图片块独占一页（第 2 页）', () {
    final paginator = ReaderPaginator(const FakeCharWidthMeasurer());
    final paginated = paginator.paginate(chapter, spec());
    expect(paginated.pages[1].isImagePage, isTrue);
    expect(paginated.pages[1].lines, isEmpty);
    final imageBlock = paginated.imageBlockOf(paginated.pages[1]);
    expect(imageBlock, isNotNull);
    expect(imageBlock!.kind, BlockKind.image);
  });

  test('锚点往返：翻页写锚点 → 同排版恢复走快路径', () {
    final paginator = ReaderPaginator(const FakeCharWidthMeasurer());
    final paginated = paginator.paginate(chapter, spec());
    for (var pageIndex = 0; pageIndex < paginated.pageCount; pageIndex++) {
      final anchor = paginated.anchorOf(pageIndex);
      expect(anchor, isNotNull);
      final restored = paginated
          .positionRestorer()
          .restore(anchor!, paginated.fingerprint);
      expect(restored.pageIndex, pageIndex);
      expect(restored.usedFastPath, isTrue);
    }
  });

  test('字号往返 24 → 28 → 24 后页码回原页 ±1', () {
    final paginator = ReaderPaginator(const FakeCharWidthMeasurer());
    final base = paginator.paginate(chapter, spec());

    final larger = ReaderLayoutSpec(
      fontSizeDp: 28,
      fontFamilyKey: 'noto_sans_sc',
      lineSpacingMode: 1,
      pageMarginMode: 1,
      viewportWidthPx: 1080,
      viewportHeightPx: 2400,
      density: 2.625,
      topInsetPx: ReaderTypography.topInsetPx(2.625),
      bottomInsetPx: ReaderTypography.bottomInsetPx(2.625),
    );
    final largerPaginated = paginator.paginate(chapter, larger);
    expect(largerPaginated.pageCount, greaterThan(base.pageCount));

    // 以第 4 页页首锚点，在 28dp 排版下恢复，再回 24dp 恢复
    final anchor = base.anchorOf(4)!;
    final restoredAt28 = largerPaginated
        .positionRestorer()
        .restore(anchor, largerPaginated.fingerprint);
    expect(restoredAt28.usedFastPath, isFalse);
    expect(restoredAt28.fallback, AnchorFallback.fingerprintMismatch);

    final anchorAt28 = largerPaginated.anchorOf(restoredAt28.pageIndex)!;
    final restoredBack = base
        .positionRestorer()
        .restore(anchorAt28, base.fingerprint);
    expect((restoredBack.pageIndex - 4).abs(), lessThanOrEqualTo(1));
  });

  test('段落越界回退章内字符偏移，不崩溃', () {
    final paginator = ReaderPaginator(const FakeCharWidthMeasurer());
    final paginated = paginator.paginate(chapter, spec());
    final anchor = ProgressAnchor(
      chapterId: chapter.chapterId,
      paragraphIndex: 9999,
      charOffsetInParagraph: 0,
      charOffsetInChapter: 0,
      pageIndex: 3,
      layoutFingerprint: paginated.fingerprint,
    );
    final restored =
        paginated.positionRestorer().restore(anchor, paginated.fingerprint);
    expect(restored.pageIndex, 0);
  });
}
