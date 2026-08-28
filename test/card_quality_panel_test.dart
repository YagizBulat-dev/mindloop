import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindloop/features/card_quality/logic/card_quality.dart';
import 'package:mindloop/features/card_quality/presentation/card_quality_panel.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('renders nothing for a clean result', (tester) async {
    await tester.pumpWidget(
      _wrap(const CardQualityPanel(result: CardQualityResult([]))),
    );
    expect(find.byType(CardQualityPanel), findsOneWidget);
    expect(find.byIcon(Icons.lightbulb_outline), findsNothing);
  });

  testWidgets('shows calm warning messages without blocking styling', (
    tester,
  ) async {
    const result = CardQualityResult([
      CardQualityIssue(
        code: 'front_too_short',
        severity: CardQualitySeverity.warning,
        message: 'Ön yüz çok kısa görünüyor.',
      ),
      CardQualityIssue(
        code: 'duplicate_front',
        severity: CardQualitySeverity.warning,
        message: 'Bu soru destede başka bir kartta da var.',
      ),
    ]);
    await tester.pumpWidget(_wrap(const CardQualityPanel(result: result)));

    expect(find.text('Ön yüz çok kısa görünüyor.'), findsOneWidget);
    expect(
      find.text('Bu soru destede başka bir kartta da var.'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.lightbulb_outline), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsNothing);
  });

  testWidgets('blocking issues use the error icon', (tester) async {
    const result = CardQualityResult([
      CardQualityIssue(
        code: 'front_empty',
        severity: CardQualitySeverity.block,
        message: 'Ön yüz boş bırakılamaz.',
      ),
    ]);
    await tester.pumpWidget(_wrap(const CardQualityPanel(result: result)));
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(find.text('Ön yüz boş bırakılamaz.'), findsOneWidget);
  });
}
