import 'package:hive/hive.dart';

part 'card_review_state.g.dart';

@HiveType(typeId: 2)
class CardReviewState extends HiveObject {
  CardReviewState({
    required this.cardId,
    this.easeFactor = 2.5,
    this.intervalDays = 0,
    this.repetitions = 0,
    required this.nextReviewDate,
    this.lastReviewedAt,
    this.snoozedUntil,
    this.isManuallyMarkedHard = false,
  });

  @HiveField(0)
  final String cardId;

  @HiveField(1)
  double easeFactor;

  @HiveField(2)
  int intervalDays;

  @HiveField(3)
  int repetitions;

  @HiveField(4)
  DateTime nextReviewDate;

  @HiveField(5)
  DateTime? lastReviewedAt;

  /// When set, the card should not appear in due reviews until this date.
  /// Useful for "snooze" / postpone functionality.
  @HiveField(6)
  DateTime? snoozedUntil;

  /// When `true`, the user has manually flagged this card as "hard" – the
  /// normal SM-2 algorithm adjustments are skipped or overridden while this
  /// flag is active.
  @HiveField(7)
  bool isManuallyMarkedHard;
}
