import 'package:flutter_test/flutter_test.dart';
import 'package:mindloop/core/utils/normalization.dart';
import 'package:mindloop/core/utils/tag_utils.dart';

void main() {
  group('normalizeForSearch', () {
    test('lowercases and strips Turkish diacritics', () {
      expect(normalizeForSearch('Türkçe'), 'turkce');
      expect(normalizeForSearch('ĞÜŞİÖÇ'), 'gusioc');
      expect(normalizeForSearch('Şükrü Özışık'), 'sukru ozisik');
    });

    test('keeps index mapping stable (1 char in, 1 char out)', () {
      expect(normalizeForSearch('Ğ').length, 1);
      expect(normalizeForSearch('İ').length, 1);
      expect(normalizeForSearch('a').length, 1);
    });

    test('empty input stays empty', () {
      expect(normalizeForSearch(''), '');
      expect(normalizeForSearch('   '), '   ');
    });
  });

  group('normalizeTags', () {
    test('removes #, trims, lowercases and de-duplicates in order', () {
      expect(
        normalizeTags([
          ' #İstanbul ',
          'istanbul',
          '  TARİH# ',
          '#',
          'a,b',
          'a',
        ]),
        ['istanbul', 'tarih', 'a', 'b'],
      );
    });

    test('drops empty entries and keeps first occurrence', () {
      expect(normalizeTags(['', '   ', '#', 'x', 'x']), ['x']);
    });

    test('comma/semicolon inside an entry acts as a separator', () {
      expect(normalizeTags(['ispanyolca; a1, dil']), [
        'ispanyolca',
        'a1',
        'dil',
      ]);
    });
  });

  group('hasTag', () {
    test('matches ignoring case, diacritics and whitespace', () {
      expect(hasTag(['üretken', 'dil'], 'ÜRETKEN'), isTrue);
      expect(hasTag(['üretken'], 'uretken'), isTrue);
      expect(hasTag(['dil'], '  Dil '), isTrue);
      expect(hasTag(['dil'], 'tarih'), isFalse);
      expect(hasTag([], 'x'), isFalse);
      expect(hasTag(['x'], '  '), isFalse);
    });
  });
}
