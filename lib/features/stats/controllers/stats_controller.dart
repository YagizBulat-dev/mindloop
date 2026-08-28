import 'package:get/get.dart';
import 'package:hive/hive.dart';

import '../../../core/reactive/due_count_revision.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/constants/app_constants.dart';
import '../../decks/data/models/app_card.dart';
import '../../decks/data/models/card_review_state.dart';
import '../../decks/data/models/deck.dart';
import '../../decks/logic/spaced_repetition.dart';
import '../../goals/controllers/daily_goal_controller.dart';
import '../../goals/data/models/daily_goal.dart';
import '../../review/data/models/learning_session.dart';
import '../logic/heatmap_computation.dart';
import '../logic/streak_computation.dart';
import '../logic/stats_computation.dart';

class DailyReviewCount {
  const DailyReviewCount(this.date, this.count);
  final DateTime date;
  final int count;
}

class StatsController extends GetxController {
  StatsController(
    this._deckBox,
    this._cardBox,
    this._reviewBox,
    this._reviewLogBox,
    this._dailyGoalBox,
    this._reviewQualityLogBox,
    this._dueCountRevision, {
    Box<LearningSession>? sessionBox,
    DailyGoalController? dailyGoalController,
  }) {
    _sessionBox = sessionBox;
    _dailyGoalController = dailyGoalController;
  }

  final Box<Deck> _deckBox;
  final Box<AppCard> _cardBox;
  final Box<CardReviewState> _reviewBox;
  final Box<int> _reviewLogBox;
  final Box<int> _dailyGoalBox;
  final Box<int> _reviewQualityLogBox;
  final DueCountRevision _dueCountRevision;

  /// Optional typed-session history (null in older tests).
  Box<LearningSession>? _sessionBox;

  /// Optional typed goal controller; falls back to the legacy primitive box.
  DailyGoalController? _dailyGoalController;
  Worker? _revisionWorker;

  // -- Streak ----------------------------------------------------------------

  /// Current consecutive-day review streak.
  final RxInt streakCount = 0.obs;

  /// Date keys that belong to the current streak (today → oldest).
  final RxList<String> streakDates = <String>[].obs;

  // -- Heatmap ---------------------------------------------------------------

  /// Daily card counts for the last 30 days (index 0 = 29 days ago).
  final RxList<int> heatmapDays = List<int>.filled(30, 0).obs;

  /// The start date of the heatmap window.
  final Rx<DateTime> heatmapStartDate = DateTime.now().obs;

  @override
  void onInit() {
    super.onInit();
    _revisionWorker = ever<int>(
      _dueCountRevision.revision,
      (_) => refreshStats(),
    );
  }

  /// Loads streak data from the review log box and updates reactive fields.
  void loadStreak() {
    final counts = getDailyReviewCountsFromBox(_reviewLogBox);
    final streak = computeCurrentStreak(counts);
    streakCount.value = streak;

    // Rebuild streakDates from today backwards.
    final dates = <String>[];
    final today = startOfDay(DateTime.now());
    for (var i = 0; i < streak; i++) {
      final date = today.subtract(Duration(days: i));
      dates.add(dayKey(date));
    }
    streakDates.assignAll(dates);
  }

  /// Called after a review is submitted or undone to refresh streak data.
  void onReviewSubmitted() {
    loadStreak();
    loadHeatmap();
  }

  void onReviewUndone() {
    loadStreak();
    loadHeatmap();
  }

  @override
  void onClose() {
    _revisionWorker?.dispose();
    super.onClose();
  }

  /// Loads heatmap data from the review log box.
  void loadHeatmap() {
    final counts = getDailyReviewCountsFromBox(_reviewLogBox);
    final today = startOfDay(DateTime.now());
    final startDate = today.subtract(const Duration(days: 29));

    heatmapDays.assignAll(heatmapDayCounts(counts));
    heatmapStartDate.value = startDate;
  }

  int get totalDecks => _deckBox.length;
  int get totalCards => _cardBox.length;
  int get reviewedCards =>
      _reviewBox.values.where((state) => state.lastReviewedAt != null).length;
  int todayCompleted({DateTime? now}) =>
      _reviewLogBox.get(dayKey(now ?? DateTime.now())) ?? 0;

  int get dailyGoal =>
      _dailyGoalController?.goalValue ??
      _dailyGoalBox.get(AppConstants.dailyGoalKey) ??
      10;

  DailyGoal? get typedDailyGoal => _dailyGoalController?.dailyGoal;

  double todayGoalProgress({DateTime? now}) =>
      (todayCompleted(now: now) / dailyGoal).clamp(0, 1).toDouble();

  int qualityCount(ReviewQuality quality, {DateTime? now, int days = 30}) {
    final today = startOfDay(now ?? DateTime.now());
    var total = 0;
    for (var index = 0; index < days; index++) {
      final date = today.subtract(Duration(days: index));
      total += _reviewQualityLogBox.get('${dayKey(date)}:${quality.name}') ?? 0;
    }
    return total;
  }

  int qualityTotal({DateTime? now, int days = 30}) => ReviewQuality.values.fold(
    0,
    (total, quality) => total + qualityCount(quality, now: now, days: days),
  );

  double successRate({DateTime? now, int days = 30}) {
    final total = qualityTotal(now: now, days: days);
    if (total == 0) return 0;
    final successful =
        qualityCount(ReviewQuality.good, now: now, days: days) +
        qualityCount(ReviewQuality.easy, now: now, days: days);
    return successful / total;
  }

  int get dueToday {
    final tomorrow = startOfNextDay(DateTime.now());
    return _cardBox.values.where((card) {
      final state = _reviewBox.get(card.id);
      return state == null || state.nextReviewDate.isBefore(tomorrow);
    }).length;
  }

  List<DailyReviewCount> last30Days({DateTime? now}) {
    final today = startOfDay(now ?? DateTime.now());
    return List.generate(30, (index) {
      final date = today.subtract(Duration(days: 29 - index));
      return DailyReviewCount(date, _reviewLogBox.get(dayKey(date)) ?? 0);
    });
  }

  /// Total reviews in the last [days] days.
  int reviewsInLastDays({DateTime? now, int days = 7}) {
    final today = startOfDay(now ?? DateTime.now());
    var total = 0;
    for (var i = 0; i < days; i++) {
      total +=
          _reviewLogBox.get(dayKey(today.subtract(Duration(days: i)))) ?? 0;
    }
    return total;
  }

  /// Success count (good + easy) on a specific day key.
  int successOn(String dayKey) =>
      (_reviewQualityLogBox.get('$dayKey:${ReviewQuality.good.name}') ?? 0) +
      (_reviewQualityLogBox.get('$dayKey:${ReviewQuality.easy.name}') ?? 0);

  List<DailyRetention> retentionLast30Days({DateTime? now}) =>
      dailyRetentionFor(
        reviewCountOn: (key) => _reviewLogBox.get(key) ?? 0,
        successCountOn: successOn,
        now: now,
      );

  StatDistributions distributions({DateTime? now}) => computeStatDistributions(
    cards: _cardBox.values,
    stateOf: (cardId) => _reviewBox.get(cardId),
    now: now,
  );

  SessionDurationSummary sessionDurations({DateTime? now}) {
    final sessions =
        _sessionBox?.values ?? const Iterable<LearningSession>.empty();
    return computeSessionDurations(sessions, now ?? DateTime.now());
  }

  void refreshStats() {
    loadStreak();
    loadHeatmap();
    update();
  }
}
