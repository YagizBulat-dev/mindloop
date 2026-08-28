import 'package:flutter_test/flutter_test.dart';
import 'package:mindloop/features/decks/data/models/deck.dart';
import 'package:mindloop/features/decks/logic/deck_filter.dart';

void main() {
  final decks = [
    Deck(
      id: '1',
      name: 'İspanyolca',
      icon: 1,
      color: 1,
      createdAt: DateTime(2026),
    ),
    Deck(
      id: '2',
      name: 'Temel Bilim',
      icon: 1,
      color: 1,
      createdAt: DateTime(2026),
    ),
  ];

  test('boş sorgu tüm desteleri döndürür', () {
    expect(filterDecksByName(decks, '  '), hasLength(2));
  });

  test('deste adını büyük küçük harften bağımsız filtreler', () {
    final result = filterDecksByName(decks, 'BİLİM');

    expect(result.map((deck) => deck.id), ['2']);
  });

  test('eşleşme yoksa boş liste döndürür', () {
    expect(filterDecksByName(decks, 'tarih'), isEmpty);
  });
}
