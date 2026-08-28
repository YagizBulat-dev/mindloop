import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

import '../../../core/utils/date_utils.dart';
import '../../decks/data/models/app_card.dart';
import '../../decks/data/models/card_review_state.dart';
import '../data/models/learning_goal.dart';
import '../logic/learning_goal_planner.dart';

class LearningGoalController extends GetxController {
  LearningGoalController(this._goalBox);

  final Box<LearningGoal> _goalBox;
  final _uuid = const Uuid();

  final RxList<LearningGoal> goals = <LearningGoal>[].obs;

  List<LearningGoal> get activeGoals =>
      goals.where((goal) => !goal.archived).toList(growable: false);

  List<LearningGoal> get archivedGoals =>
      goals.where((goal) => goal.archived).toList(growable: false);

  @override
  void onInit() {
    super.onInit();
    _refresh();
  }

  void _refresh() {
    goals.assignAll(
      _goalBox.values.toList()
        ..sort((a, b) => a.examDate.compareTo(b.examDate)),
    );
  }

  LearningGoal? goalById(String id) =>
      goals.firstWhereOrNull((goal) => goal.id == id);

  Future<LearningGoal> createGoal({
    required String title,
    required DateTime examDate,
    required List<String> deckIds,
    List<String> tags = const [],
  }) async {
    final goal = LearningGoal(
      id: _uuid.v4(),
      title: title.trim(),
      examDate: startOfDay(examDate),
      deckIds: List<String>.of(deckIds),
      tags: List<String>.of(tags),
      createdAt: DateTime.now(),
    );
    await _goalBox.put(goal.id, goal);
    _refresh();
    return goal;
  }

  Future<void> updateGoal(
    LearningGoal goal, {
    String? title,
    DateTime? examDate,
    List<String>? deckIds,
    List<String>? tags,
  }) async {
    final previous = goal.copyWith();
    goal
      ..title = (title ?? goal.title).trim()
      ..examDate = startOfDay(examDate ?? goal.examDate)
      ..deckIds = List<String>.of(deckIds ?? goal.deckIds)
      ..tags = List<String>.of(tags ?? goal.tags);
    try {
      await goal.save();
    } catch (_) {
      goal
        ..title = previous.title
        ..examDate = previous.examDate
        ..deckIds = previous.deckIds
        ..tags = previous.tags;
      rethrow;
    }
    _refresh();
  }

  Future<void> archiveGoal(String id) async {
    final goal = _goalBox.get(id);
    if (goal == null || goal.archived) return;
    goal.archived = true;
    try {
      await goal.save();
    } catch (_) {
      goal.archived = false;
      rethrow;
    }
    _refresh();
  }

  Future<void> restoreGoal(String id) async {
    final goal = _goalBox.get(id);
    if (goal == null || !goal.archived) return;
    goal.archived = false;
    try {
      await goal.save();
    } catch (_) {
      goal.archived = true;
      rethrow;
    }
    _refresh();
  }

  Future<void> deleteGoal(String id) async {
    await _goalBox.delete(id);
    _refresh();
  }

  /// Pure planner over this goal's relevant decks, using live card/review
  /// data. When the goal carries tags, the plan is scoped to cards that match
  /// at least one of them (deck + tags scope). Kept on the controller for easy
  /// access from the dashboard while all math lives in the pure
  /// [planLearningGoal] function.
  LearningGoalPlan planFor(
    LearningGoal goal, {
    required Iterable<AppCard> cards,
    required CardReviewState? Function(String cardId) stateOf,
    DateTime? now,
  }) => planLearningGoal(
    goal: goal,
    cards: cards,
    stateOf: stateOf,
    now: now,
    tagFilter: goal.tags.isEmpty ? null : goal.tags.toSet(),
  );
}
