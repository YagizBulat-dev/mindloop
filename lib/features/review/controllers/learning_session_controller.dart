import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

import '../../../core/utils/date_utils.dart';
import '../data/models/learning_session.dart';
import '../logic/session_tracker.dart';
import '../../decks/logic/spaced_repetition.dart';

class LearningSessionController extends GetxController {
  LearningSessionController(this._sessionBox);

  final Box<LearningSession> _sessionBox;
  final _uuid = const Uuid();

  InProgressSession? _current;
  InProgressSession? get current => _current;

  List<LearningSession> get sessions {
    final list = _sessionBox.values.toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return list;
  }

  /// Starts tracking a session in memory. It is only persisted when
  /// [finishSession] is called (completed or early exit).
  InProgressSession startSession({
    required SessionMode mode,
    required int plannedCount,
    DateTime? now,
  }) {
    final tracker = startSessionTracker(
      id: _uuid.v4(),
      mode: mode,
      plannedCount: plannedCount,
      now: now,
    );
    _current = tracker;
    return tracker;
  }

  void recordQuality(ReviewQuality quality) {
    final current = _current;
    if (current == null) return;
    _current = recordSessionQuality(current, quality);
  }

  void undoQuality(ReviewQuality quality) {
    final current = _current;
    if (current == null) return;
    _current = undoSessionQuality(current, quality);
  }

  /// Persists the in-memory session. Early exits are recorded with
  /// [earlyExit] true and `completed` false so they are never mistaken for a
  /// finished session.
  Future<LearningSession> finishSession({
    bool earlyExit = false,
    DateTime? now,
  }) async {
    final current = _current;
    if (current == null) {
      throw StateError('Aktif oturum yok');
    }
    final session = buildLearningSession(
      current,
      endedAt: now ?? DateTime.now(),
      earlyExit: earlyExit,
    );
    await _sessionBox.put(session.id, session);
    _current = null;
    return session;
  }

  // ---- Stats helpers (pure reads, used by the stats screen) ----

  Iterable<LearningSession> _onDay(DateTime day) => sessions.where(
    (s) => isSameDay(startOfDay(s.startedAt), startOfDay(day)),
  );

  int durationSecondsToday({DateTime? now}) {
    final today = startOfDay(now ?? DateTime.now());
    return _onDay(today).fold(0, (sum, s) => sum + s.durationSeconds);
  }

  int durationSecondsThisWeek({DateTime? now}) {
    final today = startOfDay(now ?? DateTime.now());
    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    return sessions
        .where((s) => !startOfDay(s.startedAt).isBefore(weekStart))
        .fold(0, (sum, s) => sum + s.durationSeconds);
  }

  int sessionCountToday({DateTime? now}) {
    final today = startOfDay(now ?? DateTime.now());
    return _onDay(today).length;
  }
}
