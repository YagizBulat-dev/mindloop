import 'package:flutter_test/flutter_test.dart';
import 'package:mindloop/features/decks/data/models/app_card.dart';
import 'package:mindloop/features/decks/data/models/card_review_state.dart';
import 'package:mindloop/features/decks/data/models/deck.dart';
import 'package:mindloop/features/search/controllers/search_controller.dart';
import 'package:mindloop/features/search/logic/card_search.dart';

void main() {
  final now = DateTime(2026, 8, 14, 10);

  final decks = {
    'd1': Deck(id: 'd1', name: 'İspanyolca', icon: 1, color: 1, createdAt: now),
    'd2': Deck(id: 'd2', name: 'Tarih', icon: 2, color: 2, createdAt: now),
  };

  AppCard card(
    String id,
    String deckId,
    String front,
    String back, {
    List<String> tags = const [],
  }) => AppCard(
    id: id,
    deckId: deckId,
    front: front,
    back: back,
    createdAt: now,
    tags: tags,
  );

  final cards = [
    card('c1', 'd1', '¿Cómo estás?', 'Nasılsın?', tags: ['ispanyolca', 'a1']),
    card('c2', 'd2', 'İstanbulun fethi', '1453', tags: ['tarih']),
    card('c3', 'd1', 'Buenos días', 'Günaydın', tags: []),
  ];

  final states = <String, CardReviewState>{
    'c1': CardReviewState(
      cardId: 'c1',
      repetitions: 5,
      easeFactor: 2.5,
      intervalDays: 10,
      nextReviewDate: now,
      lastReviewedAt: now.subtract(const Duration(days: 5)),
    ),
  };

  List<CardSearchHit> run(String query, {String? tagFilter}) => searchCards(
    cards: cards,
    deckOf: (id) => decks[id],
    stateOf: (id) => states[id],
    query: query,
    now: now,
    tagFilter: tagFilter,
  );

  group('searchCards matching', () {
    test('matches front with case/diacritic insensitivity', () {
      final hits = run('como');
      expect(hits.map((h) => h.card.id), ['c1']);
    });

    test('matches back text', () {
      final hits = run('nasilsin');
      expect(hits.map((h) => h.card.id), ['c1']);
    });

    test('matches tags', () {
      final hits = run('tarih');
      expect(hits.map((h) => h.card.id), ['c2']);
    });

    test('matches the deck name', () {
      final hits = run('ispanyolca');
      expect(hits.map((h) => h.card.id).toSet(), {'c1', 'c3'});
    });

    test('empty and blank queries return no results', () {
      expect(run(''), isEmpty);
      expect(run('   '), isEmpty);
    });

    test('no match returns empty', () {
      expect(run('matematik'), isEmpty);
    });

    test(
      'results are sorted by deck name (diacritic-insensitive) then time',
      () {
        final hits = run('e');
        // All three cards match "e"; order follows the normalized deck name.
        expect(hits.map((h) => h.deckName), [
          'İspanyolca',
          'İspanyolca',
          'Tarih',
        ]);
      },
    );
  });

  group('searchCards tagFilter', () {
    test('narrows results to cards carrying the tag', () {
      final hits = run('e', tagFilter: 'ispanyolca');
      expect(hits.map((h) => h.card.id), ['c1']);
    });

    test('empty when the tag filter matches nothing', () {
      expect(run('e', tagFilter: 'dil'), isEmpty);
    });
  });

  group('searchCards metrics and snippet', () {
    test('snippet wraps around the matched text', () {
      final hits = run('estás');
      expect(hits.single.snippet.toLowerCase(), contains('estás'));
    });

    test('new cards report zero strength and the new-card risk', () {
      final hits = run('fethi');
      final hit = hits.single;
      expect(hit.card.id, 'c2');
      expect(hit.memoryStrength, 0);
      expect(hit.forgettingRisk, 0.4);
      expect(hit.riskLabel, 'orta');
    });

    test('reviewed cards report a positive strength', () {
      final hits = run('estás');
      expect(hits.single.memoryStrength, greaterThan(0));
    });
  });

  group('GlobalSearchController', () {
    test('debounced query fills results and clearQuery resets', () async {
      final controller = GlobalSearchController(
        data: () => cards,
        stateOf: (id) => states[id],
        deckOf: (id) => decks[id],
        debounceDuration: const Duration(milliseconds: 50),
      )..onInit();

      controller.onQueryChanged('fethi');
      expect(controller.results, isEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 90));
      expect(controller.results, hasLength(1));

      controller.clearQuery();
      expect(controller.query.value, '');
      expect(controller.results, isEmpty);
      expect(controller.tagFilter.value, isNull);

      controller.onClose();
    });

    test('availableTags are collected from live data', () {
      final controller = GlobalSearchController(
        data: () => cards,
        stateOf: (id) => states[id],
        deckOf: (id) => decks[id],
      )..onInit();

      expect(controller.availableTags.toSet(), {'ispanyolca', 'a1', 'tarih'});
      controller.onClose();
    });

    test('reload picks up new tags without losing the query', () async {
      final extra = card('c4', 'd2', 'Yeni kart', 'cevap', tags: ['yeni']);
      final controller = GlobalSearchController(
        data: () => [...cards, extra],
        stateOf: (id) => states[id],
        deckOf: (id) => decks[id],
        debounceDuration: const Duration(milliseconds: 50),
      )..onInit();

      expect(controller.availableTags, contains('yeni'));
      controller.onQueryChanged('yeni');
      await Future<void>.delayed(const Duration(milliseconds: 90));
      expect(controller.results.single.card.id, 'c4');

      controller.setTagFilter('yeni');
      expect(controller.results, hasLength(1));
      controller.onClose();
    });
  });
}
