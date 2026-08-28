import '../data/models/card_review_state.dart';

enum ReviewQuality {
  again(0),
  hard(3),
  good(4),
  easy(5);

  const ReviewQuality(this.score);
  final int score;
}

CardReviewState calculateNextReview({
  required CardReviewState current,
  required ReviewQuality quality,
  required DateTime reviewedAt,
}) {
  final score = quality.score;
  var easeFactor = current.easeFactor;
  var repetitions = current.repetitions;
  var intervalDays = current.intervalDays;

  if (score < 3) {
    repetitions = 0;
    intervalDays = 1;
  } else {
    if (repetitions == 0) {
      intervalDays = 1;
    } else if (repetitions == 1) {
      intervalDays = 6;
    } else {
      intervalDays = (intervalDays * easeFactor).round().clamp(1, 36500);
    }
    repetitions += 1;
  }

  final difference = 5 - score;
  easeFactor += 0.1 - difference * (0.08 + difference * 0.02);
  easeFactor = easeFactor.clamp(1.3, 3.0);

  return CardReviewState(
    cardId: current.cardId,
    easeFactor: easeFactor,
    intervalDays: intervalDays,
    repetitions: repetitions,
    nextReviewDate: reviewedAt.add(Duration(days: intervalDays)),
    lastReviewedAt: reviewedAt,
  );
}
