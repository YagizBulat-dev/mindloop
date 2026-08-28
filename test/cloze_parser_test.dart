import 'package:flutter_test/flutter_test.dart';
import 'package:mindloop/features/review/logic/cloze_parser.dart';

void main() {
  group('parseCloze', () {
    test('returns plain text unchanged when no cloze markers exist', () {
      final result = parseCloze('Hello world');
      expect(result.gaps, isEmpty);
      expect(result.rendered, 'Hello world');
    });

    test('parses a single cloze marker', () {
      final result = parseCloze('The capital of Turkey is {{1::Istanbul}}');
      expect(result.gaps, hasLength(1));
      expect(result.gaps.first.index, 1);
      expect(result.gaps.first.answer, 'Istanbul');
      expect(result.rendered, 'The capital of Turkey is ______');
    });

    test('parses multiple cloze markers with different indices', () {
      final result = parseCloze(
        '{{1::Paris}} is the capital of {{2::France}}',
      );
      expect(result.gaps, hasLength(2));
      expect(result.gaps[0].index, 1);
      expect(result.gaps[0].answer, 'Paris');
      expect(result.gaps[1].index, 2);
      expect(result.gaps[1].answer, 'France');
      expect(result.rendered, '______ is the capital of ______');
    });

    test('handles same index repeated (Anki style)', () {
      final result = parseCloze(
        '{{1::Ankara}} is the capital and {{1::Ankara}} is also a big city',
      );
      expect(result.gaps, hasLength(2));
      expect(result.gaps[0].answer, 'Ankara');
      expect(result.gaps[1].answer, 'Ankara');
      expect(
        result.rendered,
        '______ is the capital and ______ is also a big city',
      );
    });

    test('handles Turkish characters correctly', () {
      final result = parseCloze(
        'Türkiye\'nin başkenti {{1::Ankara}}\'dır',
      );
      expect(result.gaps, hasLength(1));
      expect(result.gaps.first.answer, 'Ankara');
      expect(result.rendered, 'Türkiye\'nin başkenti ______\'dır');
    });

    test('returns empty gap list for text with no markers', () {
      final result = parseCloze('No cloze here at all');
      expect(result.gaps, isEmpty);
      expect(result.rendered, 'No cloze here at all');
    });

    test('handles cloze marker at the start of text', () {
      final result = parseCloze('{{1::Flutter}} is great');
      expect(result.gaps, hasLength(1));
      expect(result.gaps.first.answer, 'Flutter');
      expect(result.rendered, '______ is great');
    });

    test('handles cloze marker at the end of text', () {
      final result = parseCloze('I love {{1::Dart}}');
      expect(result.gaps, hasLength(1));
      expect(result.gaps.first.answer, 'Dart');
      expect(result.rendered, 'I love ______');
    });

    test('handles multi-word answer inside cloze', () {
      final result = parseCloze(
        'The answer is {{1::New York City}}',
      );
      expect(result.gaps, hasLength(1));
      expect(result.gaps.first.answer, 'New York City');
      expect(result.rendered, 'The answer is ______');
    });

    test('handles cloze with curly braces in surrounding text', () {
      final result = parseCloze(
        'Use {{}} for maps. The key is {{1::HashMap}}.',
      );
      expect(result.gaps, hasLength(1));
      expect(result.gaps.first.answer, 'HashMap');
    });
  });

  group('ClozeGap', () {
    test('stores index and answer', () {
      const gap = ClozeGap(index: 3, answer: 'test');
      expect(gap.index, 3);
      expect(gap.answer, 'test');
    });
  });

  group('ClozeParseResult', () {
    test('stores gaps and rendered text', () {
      const result = ClozeParseResult(
        gaps: [ClozeGap(index: 1, answer: 'a')],
        rendered: '______',
      );
      expect(result.gaps, hasLength(1));
      expect(result.rendered, '______');
    });
  });
}
