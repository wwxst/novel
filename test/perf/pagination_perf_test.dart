import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:novel/domain/models/chapter.dart';
import 'package:novel/reader/layout/cjk_text_breaker.dart';
import 'package:novel/reader/layout/reader_layout_spec.dart';
import 'package:novel/reader/layout/reader_paginator.dart';

/// 分页性能基线（纯算法，Dart VM 口径）。
///
/// 预算（docs/04-reader-engine.md §6）：单章 ≤8ms 目标，>16ms 失败线。
/// 口径说明：本测试不含字体加载、绘制与 Web 引擎启动，不能与真机帧率混用。
void main() {
  test('单章分页耗时基线（100 次取中位数）', () {
    final chapter = ChapterContent.fromJson(
      jsonDecode(
        File('test/fixtures/chapter_9101000000000000001.json')
            .readAsStringSync(),
      ) as Map<String, dynamic>,
    );
    final spec = ReaderLayoutSpec(
      fontSizeDp: 24,
      fontFamilyKey: 'NotoSansSC',
      lineSpacingMode: 1,
      pageMarginMode: 1,
      viewportWidthPx: 1080,
      viewportHeightPx: 2400,
      density: 2.625,
      topInsetPx: ReaderTypography.topInsetPx(2.625),
      bottomInsetPx: ReaderTypography.bottomInsetPx(2.625),
    );
    final paginator = ReaderPaginator(const FakeCharWidthMeasurer());

    // 预热
    for (var i = 0; i < 10; i++) {
      paginator.paginate(chapter, spec);
    }

    final samples = <int>[];
    for (var i = 0; i < 100; i++) {
      final sw = Stopwatch()..start();
      final result = paginator.paginate(chapter, spec);
      sw.stop();
      expect(result.pageCount, 8);
      samples.add(sw.elapsedMicroseconds);
    }
    samples.sort();
    final medianUs = samples[samples.length ~/ 2];
    final p95Us = samples[(samples.length * 0.95).floor()];
    // ignore: avoid_print
    print(
      'PERF pagination: median=${medianUs / 1000}ms '
      'p95=${p95Us / 1000}ms min=${samples.first / 1000}ms '
      'max=${samples.last / 1000}ms (n=${samples.length})',
    );

    // 失败线 16ms（纯算法口径）。
    expect(medianUs, lessThan(16000));
  });

  test('长章节（20k 字）分页不超过失败线', () {
    final paragraph = '那天之后，镇上的人陆续做起同一个梦，梦里都没有声音。' * 20;
    final blocks = <ContentBlock>[
      for (var i = 0; i < 40; i++)
        ContentBlock(kind: BlockKind.paragraph, text: '$i$paragraph'),
    ];
    final chapter = ChapterContent(
      chapterId: 'long',
      bookId: 'b',
      chapterIndex: 0,
      title: '长章节',
      blocks: blocks,
    );
    final spec = ReaderLayoutSpec(
      fontSizeDp: 24,
      fontFamilyKey: 'NotoSansSC',
      lineSpacingMode: 1,
      pageMarginMode: 1,
      viewportWidthPx: 1080,
      viewportHeightPx: 2400,
      density: 2.625,
      topInsetPx: ReaderTypography.topInsetPx(2.625),
      bottomInsetPx: ReaderTypography.bottomInsetPx(2.625),
    );
    final paginator = ReaderPaginator(const FakeCharWidthMeasurer());
    paginator.paginate(chapter, spec); // 预热

    final sw = Stopwatch()..start();
    final result = paginator.paginate(chapter, spec);
    sw.stop();
    // ignore: avoid_print
    print(
      'PERF long chapter: ${chapter.plainText.length} chars, '
      '${result.pageCount} pages, ${sw.elapsedMilliseconds}ms',
    );
    expect(result.pageCount, greaterThan(50));
    expect(sw.elapsedMilliseconds, lessThan(200));
  });
}
