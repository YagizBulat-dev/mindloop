import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindloop/features/decks/presentation/widgets/rescue_session_card.dart';
import 'package:mindloop/features/decks/presentation/widgets/today_summary_card.dart';
import 'package:mindloop/features/review/logic/quick_review.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('TodaySummaryCard renders summary, at-risk note and options', (
    tester,
  ) async {
    final summary = TodaySummary(
      total: 25,
      newCount: 5,
      reviewCount: 20,
      atRiskCount: 2,
      seriousBacklog: true,
    );
    await tester.pumpWidget(
      _wrap(
        TodaySummaryCard(
          summary: summary,
          completed: 3,
          goal: 10,
          onStartReview: () {},
          onQuickReview: (_) {},
        ),
      ),
    );

    expect(find.textContaining('25 kart bekliyor'), findsOneWidget);
    expect(find.textContaining('5 yeni'), findsOneWidget);
    expect(find.textContaining('20 tekrar'), findsOneWidget);
    expect(find.textContaining('2 kart için unutma riski'), findsOneWidget);
    expect(find.text('5 dk · 16 kart'), findsOneWidget);
    expect(find.text('10 dk · 25 kart'), findsOneWidget);
    expect(find.text('15 dk · 25 kart'), findsOneWidget);
    expect(find.textContaining('Tümü (25)'), findsOneWidget);
    expect(find.text('Günlük hedef: 3 / 10 kart'), findsOneWidget);
  });

  testWidgets('TodaySummaryCard shows a calm message when nothing is due', (
    tester,
  ) async {
    final summary = TodaySummary(
      total: 0,
      newCount: 0,
      reviewCount: 0,
      atRiskCount: 0,
      seriousBacklog: false,
    );
    await tester.pumpWidget(
      _wrap(
        TodaySummaryCard(
          summary: summary,
          completed: 10,
          goal: 10,
          onStartReview: () {},
          onQuickReview: (_) {},
        ),
      ),
    );

    expect(find.textContaining('Ritmini koruyorsun'), findsOneWidget);
    expect(find.text('Kontrol et'), findsOneWidget);
    expect(find.byType(ActionChip), findsNothing);
  });

  testWidgets(
    'quick chips call onQuickReview with the time budget in minutes',
    (tester) async {
      final tapped = <int>[];
      final summary = TodaySummary(
        total: 25,
        newCount: 5,
        reviewCount: 20,
        atRiskCount: 0,
        seriousBacklog: false,
      );
      await tester.pumpWidget(
        _wrap(
          TodaySummaryCard(
            summary: summary,
            completed: 0,
            goal: 10,
            onStartReview: () {},
            onQuickReview: tapped.add,
          ),
        ),
      );

      await tester.tap(find.text('5 dk · 16 kart'));
      await tester.tap(find.text('15 dk · 25 kart'));

      expect(tapped, [5, 15]);
    },
  );

  testWidgets('RescueSessionCard offers a non-judgmental 10-card session', (
    tester,
  ) async {
    var started = false;
    await tester.pumpWidget(
      _wrap(RescueSessionCard(onStart: () => started = true)),
    );

    expect(find.text('Kurtarma seansı'), findsOneWidget);
    expect(find.textContaining('sorun değil'), findsOneWidget);
    expect(find.text('10 kartla başla'), findsOneWidget);

    await tester.tap(find.text('10 kartla başla'));
    expect(started, isTrue);
  });
}
