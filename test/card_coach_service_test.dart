import 'package:flutter_test/flutter_test.dart';
import 'package:mindloop/features/card_quality/logic/card_quality.dart';
import 'package:mindloop/features/card_quality/service/card_coach_service.dart';
import 'package:mindloop/features/decks/data/models/app_card.dart';

void main() {
  final now = DateTime(2026, 8, 14);

  AppCard card(String id, String front, {String back = 'cevap'}) => AppCard(
    id: id,
    deckId: 'deckA',
    front: front,
    back: back,
    createdAt: now,
  );

  test('source describes the local heuristic provider', () {
    final coach = LocalHeuristicCardCoach();
    expect(coach.source, CardSource.localHeuristic);
    expect(CardSource.values, contains(CardSource.remote));
  });

  test('analyzeCard mirrors the pure logic and is async', () async {
    final coach = LocalHeuristicCardCoach();
    final target = card('c1', 'ab');
    final result = await coach.analyzeCard(
      target,
      siblings: [card('c2', 'ab'), card('c3', 'başka')],
    );
    expect(result.hasWarnings, isTrue);
    expect(result.hasBlocking, isFalse);
    expect(result.issues.any((i) => i.code == 'front_too_short'), isTrue);
    // A different sibling shares the normalized front, so duplicate is flagged.
    expect(result.issues.any((i) => i.code == 'duplicate_front'), isTrue);
  });

  test('analyzeCard reports empty fields as blocking', () async {
    final coach = LocalHeuristicCardCoach();
    final result = await coach.analyzeCard(card('c1', '  ', back: ''));
    expect(result.hasBlocking, isTrue);
  });

  test('custom thresholds flow through the coach', () async {
    final coach = LocalHeuristicCardCoach();
    final result = await coach.analyzeCard(
      card('c1', 'abcdef'),
      thresholds: const CardQualityThresholds(minFrontChars: 10),
    );
    expect(result.issues.any((i) => i.code == 'front_too_short'), isTrue);
  });
}
