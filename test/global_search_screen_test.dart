import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mindloop/features/decks/data/models/app_card.dart';
import 'package:mindloop/features/decks/data/models/deck.dart';
import 'package:mindloop/features/search/controllers/search_controller.dart';
import 'package:mindloop/features/search/presentation/global_search_screen.dart';

void main() {
  final now = DateTime(2026, 8, 14, 10);

  final decks = {
    'd1': Deck(id: 'd1', name: 'İspanyolca', icon: 1, color: 1, createdAt: now),
  };

  final cards = [
    AppCard(
      id: 'c1',
      deckId: 'd1',
      front: '¿Cómo estás?',
      back: 'Nasılsın?',
      createdAt: now,
      tags: const ['ispanyolca'],
    ),
    AppCard(
      id: 'c2',
      deckId: 'd1',
      front: 'Buenos días',
      back: 'Günaydın',
      createdAt: now,
    ),
  ];

  testWidgets('search screen finds cards and shows the result card', (
    tester,
  ) async {
    final controller = GlobalSearchController(
      data: () => cards,
      stateOf: (_) => null,
      deckOf: (id) => decks[id],
      debounceDuration: const Duration(milliseconds: 50),
    );
    Get.put(controller);

    await tester.pumpWidget(const GetMaterialApp(home: GlobalSearchScreen()));
    await tester.pump();

    // Initial empty state.
    expect(find.text('Ne aramak istersin?'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('global-search-field')),
      'estás',
    );
    await tester.pump(const Duration(milliseconds: 80));

    // The front appears both as the title and inside the matched snippet.
    expect(find.text('¿Cómo estás?'), findsWidgets);
    expect(find.text('İspanyolca'), findsOneWidget);
    expect(find.textContaining('Tahmini güç'), findsOneWidget);

    Get.reset();
  });

  testWidgets('clear button resets the empty state', (tester) async {
    final controller = GlobalSearchController(
      data: () => cards,
      stateOf: (_) => null,
      deckOf: (id) => decks[id],
      debounceDuration: const Duration(milliseconds: 50),
    );
    Get.put(controller);

    await tester.pumpWidget(const GetMaterialApp(home: GlobalSearchScreen()));
    await tester.pump();

    await tester.enterText(
      find.byKey(const ValueKey('global-search-field')),
      'olmayan',
    );
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text('Sonuç bulunamadı'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(find.text('Ne aramak istersin?'), findsOneWidget);

    Get.reset();
  });
}
