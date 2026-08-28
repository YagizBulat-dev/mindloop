import 'package:get/get.dart';
import 'package:hive/hive.dart';

import '../../../core/reactive/due_count_revision.dart';
import '../../../core/utils/date_utils.dart';
import '../../decks/data/models/app_card.dart';
import '../../decks/data/models/card_review_state.dart';
import '../../decks/logic/spaced_repetition.dart';
import '../data/models/learning_session.dart';
import '../logic/difficulty_override.dart';
import '../logic/learning_autopilot.dart';
import '../logic/quick_review.dart';
import 'learning_session_controller.dart';

class ReviewController extends GetxController {
  ReviewController(
    this._cardBox,
    this._reviewBox,
    this._reviewLogBox,
    this._dueCountRevision, [
    this._reviewQualityLogBox,
    this._sessionController,
  ]);

  final Box<AppCard> _cardBox;
  final Box<CardReviewState> _reviewBox;
  final Box<int> _reviewLogBox;
  final Box<int>? _reviewQualityLogBox;
  final DueCountRevision _dueCountRevision;

  /// Optional session-history tracker; wired in the app root, null in tests.
  final LearningSessionController? _sessionController;

  final RxList<AppCard> dueCards = <AppCard>[].obs;
  final RxInt currentIndex = 0.obs;
  final RxBool answerVisible = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxBool canUndo = false.obs;
  _ReviewUndo? _lastReview;

  AppCard? get currentCard => currentIndex.value < dueCards.length
      ? dueCards[currentIndex.value]
      : null;
  int get remaining =>
      (dueCards.length - currentIndex.value).clamp(0, dueCards.length);
  int get totalCards => dueCards.length;
  int get displayPosition =>
      totalCards == 0 ? 0 : (currentIndex.value + 1).clamp(1, totalCards);

  int dueCount({String? deckId, DateTime? now}) {
    _dueCountRevision.revision.value;
    final reference = now ?? DateTime.now();
    final tomorrow = startOfNextDay(reference);
    return _cardBox.values.where((card) {
      if (deckId != null && card.deckId != deckId) return false;
      final state = _reviewBox.get(card.id);
      // Exclude snoozed cards that should not appear yet.
      if (state?.snoozedUntil != null &&
          state!.snoozedUntil!.isAfter(reference)) {
        return false;
      }
      return state == null || state.nextReviewDate.isBefore(tomorrow);
    }).length;
  }

  void loadDueCards({String? deckId, DateTime? now}) {
    final reference = now ?? DateTime.now();
    final tomorrow = startOfNextDay(reference);
    final result =
        _cardBox.values.where((card) {
          if (deckId != null && card.deckId != deckId) return false;
          final state = _reviewBox.get(card.id);
          // Exclude snoozed cards that should not appear yet.
          if (state?.snoozedUntil != null &&
              state!.snoozedUntil!.isAfter(reference)) {
            return false;
          }
          return state == null || state.nextReviewDate.isBefore(tomorrow);
        }).toList()..sort((a, b) {
          final aDate = _reviewBox.get(a.id)?.nextReviewDate ?? a.createdAt;
          final bDate = _reviewBox.get(b.id)?.nextReviewDate ?? b.createdAt;
          return aDate.compareTo(bDate);
        });
    dueCards.assignAll(result);
    _resetSession();
  }

  /// Loads due cards across the decks of a learning/exam goal.
  void loadDueCardsForGoal(Iterable<String> deckIds, {DateTime? now}) {
    final deckSet = deckIds.toSet();
    final reference = now ?? DateTime.now();
    final tomorrow = startOfNextDay(reference);
    final result =
        _cardBox.values.where((card) {
          if (!deckSet.contains(card.deckId)) return false;
          final state = _reviewBox.get(card.id);
          // Exclude snoozed cards that should not appear yet.
          if (state?.snoozedUntil != null &&
              state!.snoozedUntil!.isAfter(reference)) {
            return false;
          }
          return state == null || state.nextReviewDate.isBefore(tomorrow);
        }).toList()..sort((a, b) {
          final aDate = _reviewBox.get(a.id)?.nextReviewDate ?? a.createdAt;
          final bDate = _reviewBox.get(b.id)?.nextReviewDate ?? b.createdAt;
          return aDate.compareTo(bDate);
        });
    dueCards.assignAll(result);
    _resetSession();
  }

  /// Starts a Quick Review or rescue session with the highest-priority due
  /// cards, capped by [limit]. The same SM-2 grading and scheduling flow is
  /// used, so nothing about the normal review plan changes.
  void loadQuickReview({int? limit, DateTime? now}) {
    dueCards.assignAll(
      selectQuickReviewCards(
        cards: _cardBox.values,
        stateOf: (cardId) => _reviewBox.get(cardId),
        now: now,
        limit: limit,
      ),
    );
    _resetSession();
  }

  /// Starts a time-based smart session planned by the Learning Autopilot.
  /// The pure [planTimeBudgetSession] derives a deterministic, duplicate-free
  /// card list that fits inside [minutes] of estimated review time, so this
  /// only assigns the resulting plan and resets the session.
  void loadAutopilotSession({required int minutes, DateTime? now}) {
    final plan = planTimeBudgetSession(
      cards: _cardBox.values,
      stateOf: (cardId) => _reviewBox.get(cardId),
      minutes: minutes,
      now: now,
    );
    dueCards.assignAll(plan.cards);
    _resetSession();
  }

  void _resetSession() {
    currentIndex.value = 0;
    answerVisible.value = false;
    isSubmitting.value = false;
    canUndo.value = false;
    _lastReview = null;
  }

  /// Current scheduling state for a card (used by detail views).
  CardReviewState? reviewStateFor(String cardId) => _reviewBox.get(cardId);

  /// All review states, used by the completion view to estimate next study.
  Iterable<CardReviewState> get allReviewStates => _reviewBox.values;

  /// Today's due workload summary (new vs review split, at-risk count and
  /// backlog state). Reactive via [DueCountRevision].
  TodaySummary todaySummary({DateTime? now}) {
    _dueCountRevision.revision.value;
    return computeTodaySummary(
      cards: _cardBox.values,
      stateOf: (cardId) => _reviewBox.get(cardId),
      now: now,
    );
  }

  void revealAnswer() => answerVisible.value = true;

  Future<void> submitReview(ReviewQuality quality, {DateTime? now}) async {
    if (isSubmitting.value) return;
    final card = currentCard;
    if (card == null || !answerVisible.value) return;
    isSubmitting.value = true;
    final previous = _reviewBox.get(card.id);
    final reviewedAt = now ?? DateTime.now();
    final reviewDayKey = dayKey(reviewedAt);
    final previousLogCount = _reviewLogBox.get(reviewDayKey);
    final qualityKey = _qualityKey(reviewedAt, quality);
    final previousQualityCount = _reviewQualityLogBox?.get(qualityKey);
    try {
      final current =
          previous ??
          CardReviewState(cardId: card.id, nextReviewDate: reviewedAt);
      final next = calculateNextReview(
        current: current,
        quality: quality,
        reviewedAt: reviewedAt,
      );
      await _reviewBox.put(card.id, next);
      try {
        await _reviewLogBox.put(reviewDayKey, (previousLogCount ?? 0) + 1);
        if (_reviewQualityLogBox != null) {
          await _reviewQualityLogBox.put(
            qualityKey,
            (previousQualityCount ?? 0) + 1,
          );
        }
      } catch (_) {
        if (previous == null) {
          await _reviewBox.delete(card.id);
        } else {
          await _reviewBox.put(card.id, previous);
        }
        if (previousLogCount == null) {
          await _reviewLogBox.delete(reviewDayKey);
        } else {
          await _reviewLogBox.put(reviewDayKey, previousLogCount);
        }
        if (_reviewQualityLogBox != null) {
          if (previousQualityCount == null) {
            await _reviewQualityLogBox.delete(qualityKey);
          } else {
            await _reviewQualityLogBox.put(qualityKey, previousQualityCount);
          }
        }
        rethrow;
      }
      _lastReview = _ReviewUndo(
        cardId: card.id,
        previousState: previous,
        dayKey: reviewDayKey,
        previousLogCount: previousLogCount,
        qualityKey: qualityKey,
        previousQualityCount: previousQualityCount,
        reviewedIndex: currentIndex.value,
        quality: quality,
      );
      canUndo.value = true;
      _sessionController?.recordQuality(quality);
      currentIndex.value += 1;
      answerVisible.value = false;
      _dueCountRevision.invalidate();
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> undoLastReview() async {
    if (isSubmitting.value || !canUndo.value) return false;
    final undo = _lastReview;
    if (undo == null || currentIndex.value != undo.reviewedIndex + 1) {
      canUndo.value = false;
      _lastReview = null;
      return false;
    }
    isSubmitting.value = true;
    final currentState = _reviewBox.get(undo.cardId);
    final currentLogCount = _reviewLogBox.get(undo.dayKey);
    final currentQualityCount = _reviewQualityLogBox?.get(undo.qualityKey);
    try {
      if (undo.previousState == null) {
        await _reviewBox.delete(undo.cardId);
      } else {
        await _reviewBox.put(undo.cardId, undo.previousState!);
      }
      if (undo.previousLogCount == null) {
        await _reviewLogBox.delete(undo.dayKey);
      } else {
        await _reviewLogBox.put(undo.dayKey, undo.previousLogCount!);
      }
      if (_reviewQualityLogBox != null) {
        if (undo.previousQualityCount == null) {
          await _reviewQualityLogBox.delete(undo.qualityKey);
        } else {
          await _reviewQualityLogBox.put(
            undo.qualityKey,
            undo.previousQualityCount!,
          );
        }
      }
      currentIndex.value = undo.reviewedIndex;
      answerVisible.value = true;
      canUndo.value = false;
      _lastReview = null;
      _sessionController?.undoQuality(undo.quality);
      _dueCountRevision.invalidate();
      return true;
    } catch (_) {
      try {
        if (currentState == null) {
          await _reviewBox.delete(undo.cardId);
        } else {
          await _reviewBox.put(undo.cardId, currentState);
        }
        if (currentLogCount == null) {
          await _reviewLogBox.delete(undo.dayKey);
        } else {
          await _reviewLogBox.put(undo.dayKey, currentLogCount);
        }
        if (_reviewQualityLogBox != null) {
          if (currentQualityCount == null) {
            await _reviewQualityLogBox.delete(undo.qualityKey);
          } else {
            await _reviewQualityLogBox.put(
              undo.qualityKey,
              currentQualityCount,
            );
          }
        }
      } catch (_) {
        canUndo.value = false;
        _lastReview = null;
      }
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  // ---------------------------------------------------------------------------
  // Snooze
  // ---------------------------------------------------------------------------

  /// Postpones the current card until [duration] from now.
  ///
  /// The card is removed from the active review list and its `snoozedUntil`
  /// field is persisted so it won't appear in `loadDueCards` until the snooze
  /// window expires.
  Future<void> snoozeCurrentCard(Duration duration, {DateTime? now}) async {
    final card = currentCard;
    if (card == null) return;
    final reference = now ?? DateTime.now();
    final snoozedUntil = reference.add(duration);
    final previous = _reviewBox.get(card.id);
    final current =
        previous ??
        CardReviewState(cardId: card.id, nextReviewDate: reference);
    final updated = CardReviewState(
      cardId: card.id,
      easeFactor: current.easeFactor,
      intervalDays: current.intervalDays,
      repetitions: current.repetitions,
      nextReviewDate: current.nextReviewDate,
      lastReviewedAt: current.lastReviewedAt,
      snoozedUntil: snoozedUntil,
      isManuallyMarkedHard: current.isManuallyMarkedHard,
    );
    await _reviewBox.put(card.id, updated);
    dueCards.removeAt(currentIndex.value);
    if (currentIndex.value >= dueCards.length) {
      currentIndex.value = dueCards.length;
    }
    answerVisible.value = false;
    _dueCountRevision.invalidate();
  }

  // ---------------------------------------------------------------------------
  // Difficulty override
  // ---------------------------------------------------------------------------

  /// Submits a normal review and then applies a manual ease-factor override
  /// on top of the SM-2-computed state.
  ///
  /// The flow is:
  /// 1. Normal `submitReview` (persists SM-2 result, logs, advances index).
  /// 2. Reads back the freshly-written state and applies the override.
  Future<void> submitReviewWithOverride(
    ReviewQuality quality,
    double customEaseFactor, {
    DateTime? now,
  }) async {
    // The card index *before* submitReview advances it.
    final cardIndex = currentIndex.value;
    if (cardIndex >= dueCards.length) return;
    final cardId = dueCards[cardIndex].id;

    await submitReview(quality, now: now);

    // After submitReview the state is persisted; override it.
    final state = _reviewBox.get(cardId);
    if (state == null) return;
    final overridden = applyManualDifficultyOverride(state, customEaseFactor);
    await _reviewBox.put(cardId, overridden);
  }

  String _qualityKey(DateTime date, ReviewQuality quality) =>
      '${dayKey(date)}:${quality.name}';
}

/// Route arguments for the review screen.
///
/// Accepted shapes, matching the pre-existing convention where `null` means
/// "all decks" and a `String` means a deck id:
/// - `null` → full session over all due cards
/// - `String deckId` → full session limited to that deck
/// - `Map` with `deckId`, `quick`, `limit` and/or `minutes` → prioritized
///   Quick Review / rescue session (card-count based via `limit`, or a
///   time-based Learning Autopilot session via `minutes`)
class ReviewSessionArgs {
  const ReviewSessionArgs({
    this.deckId,
    this.quick = false,
    this.limit,
    this.minutes,
    this.rescue = false,
    this.examGoalId,
  });

  final String? deckId;
  final bool quick;
  final int? limit;

  /// Learning Autopilot time budget in minutes. Takes precedence over
  /// [limit] when both are present.
  final int? minutes;

  /// True when started from the rescue-session card.
  final bool rescue;

  /// Learning/exam goal id when started from a learning goal.
  final String? examGoalId;

  SessionMode get sessionMode {
    if (minutes != null) return SessionMode.autopilot;
    if (rescue) return SessionMode.rescue;
    if (examGoalId != null) return SessionMode.exam;
    if (quick) return SessionMode.quick;
    return SessionMode.normal;
  }

  /// Returns `null` for arguments that cannot describe a valid session.
  static ReviewSessionArgs? from(dynamic arguments) {
    if (arguments == null) return const ReviewSessionArgs();
    if (arguments is String) {
      final deckId = arguments.trim();
      return deckId.isEmpty ? null : ReviewSessionArgs(deckId: deckId);
    }
    if (arguments is Map) {
      final rawDeckId = arguments['deckId'];
      final rawLimit = arguments['limit'];
      final rawMinutes = arguments['minutes'];
      final rawExamGoalId = arguments['examGoalId'];
      return ReviewSessionArgs(
        deckId: rawDeckId is String && rawDeckId.trim().isNotEmpty
            ? rawDeckId.trim()
            : null,
        quick: arguments['quick'] == true,
        limit: rawLimit is int && rawLimit > 0 ? rawLimit : null,
        minutes: rawMinutes is int && rawMinutes > 0 ? rawMinutes : null,
        rescue: arguments['rescue'] == true,
        examGoalId: rawExamGoalId is String && rawExamGoalId.trim().isNotEmpty
            ? rawExamGoalId.trim()
            : null,
      );
    }
    return null;
  }
}

class _ReviewUndo {
  const _ReviewUndo({
    required this.cardId,
    required this.previousState,
    required this.dayKey,
    required this.previousLogCount,
    required this.qualityKey,
    required this.previousQualityCount,
    required this.reviewedIndex,
    required this.quality,
  });

  final String cardId;
  final CardReviewState? previousState;
  final String dayKey;
  final int? previousLogCount;
  final String qualityKey;
  final int? previousQualityCount;
  final int reviewedIndex;
  final ReviewQuality quality;
}
