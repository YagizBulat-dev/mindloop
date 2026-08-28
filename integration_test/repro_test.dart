import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:integration_test/integration_test.dart';

import 'package:mindloop/core/constants/app_constants.dart';
import 'package:mindloop/features/decks/controllers/deck_controller.dart';
import 'package:mindloop/main.dart' as app;

Future<void> main() async {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('repro journey for _dependents.isEmpty', (tester) async {
    Future<void> pumpN(int n) async {
      for (var i = 0; i < n; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }
    }

    await app.main();
    await pumpN(6);

    await tester.tap(find.widgetWithText(NavigationDestination, 'Ayarlar'));
    await pumpN(3);
    await tester.tap(find.text('Koyu'));
    await pumpN(4);

    await tester.tap(find.text('Açık'));
    await pumpN(4);

    await tester.tap(find.widgetWithText(NavigationDestination, 'İstatistikler'));
    await pumpN(3);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Desteler'));
    await pumpN(3);

    await tester.tap(find.byType(FloatingActionButton));
    await pumpN(3);
    await tester.enterText(find.byType(TextFormField), 'Repro Deck');
    await pumpN(2);
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
    await pumpN(4);

    await tester.tap(find.text('Repro Deck'));
    await pumpN(4);

    final deckCtrl = Get.find<DeckController>();
    final deck = deckCtrl.decks.firstWhere((d) => d.name == 'Repro Deck');
    await deckCtrl.addCard(deckId: deck.id, front: 'Q1', back: 'A1');
    await pumpN(3);
    Get.toNamed(AppConstants.reviewRoute, arguments: deck.id);
    await pumpN(5);

    await tester.tap(find.byIcon(Icons.close));
    await pumpN(3);
    await tester.tap(find.widgetWithText(FilledButton, 'Çık'));
    await pumpN(5);

    expect(true, isTrue);
  });
}