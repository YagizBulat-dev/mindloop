import 'package:hive/hive.dart';

part 'learning_goal.g.dart';

/// A user-defined exam/learning goal: a title, an exam date and at least one
/// deck. Tags are optional (kept empty until a later stage adds tagging).
@HiveType(typeId: 4)
class LearningGoal extends HiveObject {
  LearningGoal({
    required this.id,
    required this.title,
    required this.examDate,
    required this.deckIds,
    this.tags = const [],
    required this.createdAt,
    this.archived = false,
  });

  @HiveField(0)
  final String id;

  @HiveField(1)
  String title;

  @HiveField(2)
  DateTime examDate;

  @HiveField(3)
  List<String> deckIds;

  @HiveField(4)
  List<String> tags;

  @HiveField(5)
  final DateTime createdAt;

  @HiveField(6)
  bool archived;

  bool get isArchived => archived;

  LearningGoal copyWith({
    String? title,
    DateTime? examDate,
    List<String>? deckIds,
    List<String>? tags,
    bool? archived,
  }) => LearningGoal(
    id: id,
    title: title ?? this.title,
    examDate: examDate ?? this.examDate,
    deckIds: deckIds ?? this.deckIds,
    tags: tags ?? this.tags,
    createdAt: createdAt,
    archived: archived ?? this.archived,
  );
}
