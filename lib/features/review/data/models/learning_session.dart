import 'package:hive/hive.dart';

part 'learning_session.g.dart';

/// How a review session was started.
enum SessionMode {
  /// Full session over all due cards (default "günlük tekrar").
  normal,

  /// Card-count-bounded Quick Review session.
  quick,

  /// Rescue session (prioritized 10-card catch-up).
  rescue,

  /// Session started from an exam / learning goal.
  exam,

  /// Time-budgeted Learning Autopilot session (5/10/15 minutes).
  autopilot,
}

/// A persisted review session record: when it ran, in which mode, how many
/// cards were planned/completed, the quality distribution and its real
/// duration. Early exits are recorded with [earlyExit] true and are never
/// mistaken for completed sessions.
@HiveType(typeId: 5)
class LearningSession extends HiveObject {
  LearningSession({
    required this.id,
    required this.mode,
    required this.startedAt,
    required this.endedAt,
    required this.plannedCount,
    required this.completedCount,
    required this.qualityCounts,
    required this.durationSeconds,
    this.earlyExit = false,
    this.completed = false,
  });

  @HiveField(0)
  final String id;

  @HiveField(1)
  final SessionMode mode;

  @HiveField(2)
  final DateTime startedAt;

  @HiveField(3)
  final DateTime endedAt;

  @HiveField(4)
  final int plannedCount;

  @HiveField(5)
  final int completedCount;

  /// Counts indexed by `ReviewQuality.values` order
  /// (again, hard, good, easy).
  @HiveField(6)
  final List<int> qualityCounts;

  @HiveField(7)
  final int durationSeconds;

  @HiveField(8)
  final bool earlyExit;

  @HiveField(9)
  final bool completed;

  int qualityCountAt(int index) =>
      index >= 0 && index < qualityCounts.length ? qualityCounts[index] : 0;
}
