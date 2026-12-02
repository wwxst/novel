import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:novel/domain/models/chapter.dart';
import 'package:novel/reader/layout/cjk_text_breaker.dart';
import 'package:novel/reader/layout/reader_layout_spec.dart';
import 'package:novel/reader/layout/reader_paginator.dart';
import 'package:novel/reader/ui/semantics_text.dart';

void main() {
  late ChapterContent chapter;
  late PaginatedChapter paginated;

  setUpAll(() {
    chapter = ChapterContent.fromJson(
      jsonDecode(
        File('test/fixtures/chapter_9101000000000000001.json')
            .readAsStringSync(),
      ) as Map<String, dynamic>,
    );
    paginated = ReaderPaginator(const FakeCharWidthMeasurer()).paginate(
      chapter,
      ReaderLayoutSpec(
        fontSizeDp: 24,
        fontFamilyKey: 'NotoSansSC',
        lineSpacingMode: 1,
        pageMarginMode: 1,
        viewportWidthPx: 1080,
        viewportHeightPx: 2400,
        density: 2.625,
        topInsetPx: ReaderTypography.topInsetPx(2.625),
        bottomInsetPx: ReaderTypography.bottomInsetPx(2.625),
      ),
    );
  });

  test('首页语义文本包含章标题与正文', () {
    final text = pageSemanticsText(paginated, paginated.pages.first);
    expect(text, contains('第1章 雨落'));
    expect(text, contains('那天之后'));
  });

  test('整章语义文本包含全部正文与插图说明（无遗漏、无重复）', () {
    final buffer = StringBuffer();
    for (final page in paginated.pages) {
      buffer.write(pageSemanticsText(paginated, page));
    }
    final joined = buffer.toString().replaceAll(RegExp(r'\s'), '');

    // 标题 + 每个正文块恰好出现一次。
    expect('第1章雨落'.allMatches(joined).length, 1);
    for (final block in chapter.blocks) {
      if (block.kind == BlockKind.image) {
        final alt = block.alt.replaceAll(RegExp(r'\s'), '');
        expect(joined, contains('插图：$alt'));
      } else if (block.text.isNotEmpty) {
        final text = block.text.replaceAll(RegExp(r'\s'), '');
        expect(
          joined.split(text).length - 1,
          1,
          reason: '段落应恰好出现一次：$text',
        );
      }
    }
  });

  test('图片页语义文本为插图说明', () {
    final imagePage = paginated.pages.firstWhere((p) => p.isImagePage);
    final text = pageSemanticsText(paginated, imagePage);
    expect(text, startsWith('插图'));
  });
}
