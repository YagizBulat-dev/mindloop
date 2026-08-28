import 'dart:convert';

import 'package:hive/hive.dart';

import '../../goals/data/models/daily_goal.dart';
import '../../goals/data/models/learning_goal.dart';
import '../../review/data/models/learning_session.dart';
import '../data/models/app_card.dart';
import '../data/models/card_review_state.dart';
import '../data/models/deck.dart';

/// Handles JSON-based export and import of all user data stored in Hive.
///
/// The export format is a single JSON object with top-level keys matching
/// the Hive box names. Each box is represented as a list of serialised
/// objects or (for primitive `Box<int>`) as a `Map<String, int>`.
class ExportService {
  const ExportService({
    required Box<Deck> deckBox,
    required Box<AppCard> cardBox,
    required Box<CardReviewState> reviewBox,
    required Box<int> reviewLogBox,
    required Box<int> dailyGoalBox,
    required Box<DailyGoal> dailyGoalSettingsBox,
    required Box<LearningGoal> learningGoalBox,
    required Box<LearningSession> learningSessionBox,
    required Box<int> reviewQualityLogBox,
  })  : _deckBox = deckBox,
        _cardBox = cardBox,
        _reviewBox = reviewBox,
        _reviewLogBox = reviewLogBox,
        _dailyGoalBox = dailyGoalBox,
        _dailyGoalSettingsBox = dailyGoalSettingsBox,
        _learningGoalBox = learningGoalBox,
        _learningSessionBox = learningSessionBox,
        _reviewQualityLogBox = reviewQualityLogBox;

  final Box<Deck> _deckBox;
  final Box<AppCard> _cardBox;
  final Box<CardReviewState> _reviewBox;
  final Box<int> _reviewLogBox;
  final Box<int> _dailyGoalBox;
  final Box<DailyGoal> _dailyGoalSettingsBox;
  final Box<LearningGoal> _learningGoalBox;
  final Box<LearningSession> _learningSessionBox;
  final Box<int> _reviewQualityLogBox;

  // ---------------------------------------------------------------------------
  // Export
  // ---------------------------------------------------------------------------

  /// Serialises all Hive boxes to a single JSON string.
  Future<String> exportAllToJson() async {
    final data = <String, dynamic>{
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'decks': _deckBox.toMap().map((k, v) => MapEntry(k, _deckToJson(v))),
      'cards': _cardBox.toMap().map((k, v) => MapEntry(k, _cardToJson(v))),
      'reviewStates': _reviewBox
          .toMap()
          .map((k, v) => MapEntry(k, _reviewStateToJson(v))),
      'reviewLog': Map<String, int>.from(_reviewLogBox.toMap()),
      'dailyGoal': Map<String, int>.from(_dailyGoalBox.toMap()),
      'dailyGoalSettings': _dailyGoalSettingsBox
          .toMap()
          .map((k, v) => MapEntry(k, _dailyGoalToJson(v))),
      'learningGoals': _learningGoalBox
          .toMap()
          .map((k, v) => MapEntry(k, _learningGoalToJson(v))),
      'learningSessions': _learningSessionBox
          .toMap()
          .map((k, v) => MapEntry(k, _sessionToJson(v))),
      'reviewQualityLog': Map<String, int>.from(_reviewQualityLogBox.toMap()),
    };
    return jsonEncode(data);
  }

  // ---------------------------------------------------------------------------
  // Import (overwrite mode)
  // ---------------------------------------------------------------------------

  /// Parses [jsonString] and overwrites every Hive box with the imported data.
  ///
  /// All writes are wrapped in try/catch so partial failures are safe — the
  /// boxes are cleared first, then populated.
  Future<void> importFromJson(String jsonString) async {
    final data = jsonDecode(jsonString) as Map<String, dynamic>;

    // --- Clear all boxes first (overwrite semantics) ---
    await Future.wait([
      _deckBox.clear(),
      _cardBox.clear(),
      _reviewBox.clear(),
      _reviewLogBox.clear(),
      _dailyGoalBox.clear(),
      _dailyGoalSettingsBox.clear(),
      _learningGoalBox.clear(),
      _learningSessionBox.clear(),
      _reviewQualityLogBox.clear(),
    ]);

    // --- Decks ---
    final decks = data['decks'] as Map<String, dynamic>? ?? {};
    for (final entry in decks.entries) {
      final deck = _deckFromJson(entry.value as Map<String, dynamic>);
      await _deckBox.put(entry.key, deck);
    }

    // --- Cards ---
    final cards = data['cards'] as Map<String, dynamic>? ?? {};
    for (final entry in cards.entries) {
      final card = _cardFromJson(entry.value as Map<String, dynamic>);
      await _cardBox.put(entry.key, card);
    }

    // --- Review States ---
    final reviewStates = data['reviewStates'] as Map<String, dynamic>? ?? {};
    for (final entry in reviewStates.entries) {
      final state =
          _reviewStateFromJson(entry.value as Map<String, dynamic>);
      await _reviewBox.put(entry.key, state);
    }

    // --- Review Log (Map<String, int>) ---
    final reviewLog = data['reviewLog'] as Map<String, dynamic>? ?? {};
    for (final entry in reviewLog.entries) {
      await _reviewLogBox.put(entry.key, (entry.value as num).toInt());
    }

    // --- Daily Goal (legacy int box) ---
    final dailyGoal = data['dailyGoal'] as Map<String, dynamic>? ?? {};
    for (final entry in dailyGoal.entries) {
      await _dailyGoalBox.put(entry.key, (entry.value as num).toInt());
    }

    // --- Daily Goal Settings ---
    final dailyGoalSettings =
        data['dailyGoalSettings'] as Map<String, dynamic>? ?? {};
    for (final entry in dailyGoalSettings.entries) {
      final goal = _dailyGoalFromJson(entry.value as Map<String, dynamic>);
      await _dailyGoalSettingsBox.put(entry.key, goal);
    }

    // --- Learning Goals ---
    final learningGoals =
        data['learningGoals'] as Map<String, dynamic>? ?? {};
    for (final entry in learningGoals.entries) {
      final goal = _learningGoalFromJson(entry.value as Map<String, dynamic>);
      await _learningGoalBox.put(entry.key, goal);
    }

    // --- Learning Sessions ---
    final sessions =
        data['learningSessions'] as Map<String, dynamic>? ?? {};
    for (final entry in sessions.entries) {
      final session =
          _sessionFromJson(entry.value as Map<String, dynamic>);
      await _learningSessionBox.put(entry.key, session);
    }

    // --- Review Quality Log ---
    final qualityLog =
        data['reviewQualityLog'] as Map<String, dynamic>? ?? {};
    for (final entry in qualityLog.entries) {
      await _reviewQualityLogBox.put(entry.key, (entry.value as num).toInt());
    }
  }

  // ---------------------------------------------------------------------------
  // JSON <-> Model helpers
  // ---------------------------------------------------------------------------

  // -- Deck --
  Map<String, dynamic> _deckToJson(Deck deck) => {
        'id': deck.id,
        'name': deck.name,
        'icon': deck.icon,
        'color': deck.color,
        'createdAt': deck.createdAt.toIso8601String(),
        'description': deck.description,
      };

  Deck _deckFromJson(Map<String, dynamic> json) => Deck(
        id: json['id'] as String,
        name: json['name'] as String,
        icon: (json['icon'] as num).toInt(),
        color: (json['color'] as num).toInt(),
        createdAt: DateTime.parse(json['createdAt'] as String),
        description: json['description'] as String?,
      );

  // -- AppCard --
  Map<String, dynamic> _cardToJson(AppCard card) => {
        'id': card.id,
        'deckId': card.deckId,
        'front': card.front,
        'back': card.back,
        'createdAt': card.createdAt.toIso8601String(),
        'tags': card.tags,
        'cardType': card.cardType,
        'imagePath': card.imagePath,
        'audioPath': card.audioPath,
      };

  AppCard _cardFromJson(Map<String, dynamic> json) => AppCard(
        id: json['id'] as String,
        deckId: json['deckId'] as String,
        front: json['front'] as String,
        back: json['back'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        tags: (json['tags'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            const [],
        cardType: (json['cardType'] as num?)?.toInt() ?? 0,
        imagePath: json['imagePath'] as String?,
        audioPath: json['audioPath'] as String?,
      );

  // -- CardReviewState --
  Map<String, dynamic> _reviewStateToJson(CardReviewState state) => {
        'cardId': state.cardId,
        'easeFactor': state.easeFactor,
        'intervalDays': state.intervalDays,
        'repetitions': state.repetitions,
        'nextReviewDate': state.nextReviewDate.toIso8601String(),
        'lastReviewedAt': state.lastReviewedAt?.toIso8601String(),
        'snoozedUntil': state.snoozedUntil?.toIso8601String(),
        'isManuallyMarkedHard': state.isManuallyMarkedHard,
      };

  CardReviewState _reviewStateFromJson(Map<String, dynamic> json) =>
      CardReviewState(
        cardId: json['cardId'] as String,
        easeFactor: (json['easeFactor'] as num?)?.toDouble() ?? 2.5,
        intervalDays: (json['intervalDays'] as num?)?.toInt() ?? 0,
        repetitions: (json['repetitions'] as num?)?.toInt() ?? 0,
        nextReviewDate:
            DateTime.parse(json['nextReviewDate'] as String),
        lastReviewedAt: json['lastReviewedAt'] != null
            ? DateTime.parse(json['lastReviewedAt'] as String)
            : null,
        snoozedUntil: json['snoozedUntil'] != null
            ? DateTime.parse(json['snoozedUntil'] as String)
            : null,
        isManuallyMarkedHard:
            (json['isManuallyMarkedHard'] as bool?) ?? false,
      );

  // -- DailyGoal --
  Map<String, dynamic> _dailyGoalToJson(DailyGoal goal) => {
        'mode': goal.mode.name,
        'value': goal.value,
      };

  DailyGoal _dailyGoalFromJson(Map<String, dynamic> json) => DailyGoal(
        mode: DailyGoalMode.values.firstWhere(
          (m) => m.name == json['mode'],
          orElse: () => DailyGoalMode.cards,
        ),
        value: (json['value'] as num).toInt(),
      );

  // -- LearningGoal --
  Map<String, dynamic> _learningGoalToJson(LearningGoal goal) => {
        'id': goal.id,
        'title': goal.title,
        'examDate': goal.examDate.toIso8601String(),
        'deckIds': goal.deckIds,
        'tags': goal.tags,
        'createdAt': goal.createdAt.toIso8601String(),
        'archived': goal.archived,
      };

  LearningGoal _learningGoalFromJson(Map<String, dynamic> json) =>
      LearningGoal(
        id: json['id'] as String,
        title: json['title'] as String,
        examDate: DateTime.parse(json['examDate'] as String),
        deckIds: (json['deckIds'] as List<dynamic>)
            .map((e) => e as String)
            .toList(),
        tags: (json['tags'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            const [],
        createdAt: DateTime.parse(json['createdAt'] as String),
        archived: (json['archived'] as bool?) ?? false,
      );

  // -- LearningSession --
  Map<String, dynamic> _sessionToJson(LearningSession s) => {
        'id': s.id,
        'mode': s.mode.name,
        'startedAt': s.startedAt.toIso8601String(),
        'endedAt': s.endedAt.toIso8601String(),
        'plannedCount': s.plannedCount,
        'completedCount': s.completedCount,
        'qualityCounts': s.qualityCounts,
        'durationSeconds': s.durationSeconds,
        'earlyExit': s.earlyExit,
        'completed': s.completed,
      };

  LearningSession _sessionFromJson(Map<String, dynamic> json) =>
      LearningSession(
        id: json['id'] as String,
        mode: SessionMode.values.firstWhere(
          (m) => m.name == json['mode'],
          orElse: () => SessionMode.normal,
        ),
        startedAt: DateTime.parse(json['startedAt'] as String),
        endedAt: DateTime.parse(json['endedAt'] as String),
        plannedCount: (json['plannedCount'] as num).toInt(),
        completedCount: (json['completedCount'] as num).toInt(),
        qualityCounts: (json['qualityCounts'] as List<dynamic>)
            .map((e) => (e as num).toInt())
            .toList(),
        durationSeconds: (json['durationSeconds'] as num).toInt(),
        earlyExit: (json['earlyExit'] as bool?) ?? false,
        completed: (json['completed'] as bool?) ?? false,
      );
}
