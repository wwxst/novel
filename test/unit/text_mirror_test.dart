import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:novel/domain/models/chapter.dart';
import 'package:novel/reader/layout/cjk_text_breaker.dart';
import 'package:novel/reader/layout/reader_layout_spec.dart';
import 'package:novel/reader/layout/reader_paginator.dart';
import 'package:novel/reader/ui/text_mirror.dart';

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

  test('整章镜像包含全部正文与插图说明，标题只出现一次', () {
    final mirror = chapterMirrorText(paginated);
    expect(mirror.split('第1章 雨落').length - 1, 1);
    for (final block in chapter.blocks) {
      if (block.kind == BlockKind.image) {
        expect(mirror, contains('［插图：${block.alt}］'));
      } else if (block.text.isNotEmpty) {
        expect(
          mirror.split(block.text).length - 1,
          1,
          reason: '段落应恰好出现一次：${block.text}',
        );
      }
    }
  });

  test('逐页镜像拼接后覆盖整章（无重复、无遗漏）', () {
    final pages = StringBuffer();
    for (final page in paginated.pages) {
      pages.write(pageMirrorText(paginated, page));
    }
    final joined = pages.toString().replaceAll(RegExp(r'\s'), '');
    for (final block in chapter.blocks) {
      if (block.kind == BlockKind.image) continue;
      final text = block.text.replaceAll(RegExp(r'\s'), '');
      if (text.isEmpty) continue;
      expect(joined.split(text).length - 1, 1, reason: '段落应出现一次：$text');
    }
  });
}
