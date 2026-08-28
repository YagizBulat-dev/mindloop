import 'package:hive/hive.dart';

part 'deck.g.dart';

@HiveType(typeId: 0)
class Deck extends HiveObject {
  Deck({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.createdAt,
    this.description,
  });

  @HiveField(0)
  final String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  int icon;

  @HiveField(3)
  int color;

  @HiveField(4)
  final DateTime createdAt;

  /// Optional deck description shown in the deck header / detail screen.
  @HiveField(5)
  String? description;
}
