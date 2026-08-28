import 'package:hive/hive.dart';

part 'app_card.g.dart';

// ---------------------------------------------------------------------------
// CardType enum
// ---------------------------------------------------------------------------

/// Determines how the card is presented during a review session.
///
/// The integer [value] is what gets persisted in Hive; use [CardType.fromValue]
/// to round-trip safely (old records that stored `null` or an unknown value
/// will map to [CardType.basic]).
enum CardType {
  /// Standard front → back card.
  basic(0),

  /// Back → front (reverse) card.
  reverse(1),

  /// Cloze / fill-in-the-blank card.
  cloze(2);

  const CardType(this.value);

  /// The integer stored in Hive.
  final int value;

  /// Converts an [int] back to the enum, falling back to [CardType.basic] for
  /// unknown values – this keeps old data migration-safe.
  static CardType fromValue(int? value) {
    if (value == null) return CardType.basic;
    return CardType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => CardType.basic,
    );
  }
}

// ---------------------------------------------------------------------------
// AppCard
// ---------------------------------------------------------------------------

@HiveType(typeId: 1)
class AppCard extends HiveObject {
  /// Default (positional-named) constructor.
  AppCard({
    required this.id,
    required this.deckId,
    required this.front,
    required this.back,
    required this.createdAt,
    this.tags = const [],
    this.cardType = 0,
    this.imagePath,
    this.audioPath,
  });

  // -- Builder (named) constructors -----------------------------------------

  /// Creates a standard front → back card.
  AppCard.basic({
    required String id,
    required String deckId,
    required String front,
    required String back,
    DateTime? createdAt,
    List<String> tags = const [],
    String? imagePath,
    String? audioPath,
  }) : this(
          id: id,
          deckId: deckId,
          front: front,
          back: back,
          createdAt: createdAt ?? DateTime.now(),
          tags: tags,
          cardType: CardType.basic.value,
          imagePath: imagePath,
          audioPath: audioPath,
        );

  /// Creates a reverse (back → front) card.
  AppCard.reverse({
    required String id,
    required String deckId,
    required String front,
    required String back,
    DateTime? createdAt,
    List<String> tags = const [],
    String? imagePath,
    String? audioPath,
  }) : this(
          id: id,
          deckId: deckId,
          front: front,
          back: back,
          createdAt: createdAt ?? DateTime.now(),
          tags: tags,
          cardType: CardType.reverse.value,
          imagePath: imagePath,
          audioPath: audioPath,
        );

  /// Creates a cloze (fill-in-the-blank) card.
  AppCard.cloze({
    required String id,
    required String deckId,
    required String front,
    required String back,
    DateTime? createdAt,
    List<String> tags = const [],
    String? imagePath,
    String? audioPath,
  }) : this(
          id: id,
          deckId: deckId,
          front: front,
          back: back,
          createdAt: createdAt ?? DateTime.now(),
          tags: tags,
          cardType: CardType.cloze.value,
          imagePath: imagePath,
          audioPath: audioPath,
        );

  // -- Fields ----------------------------------------------------------------

  @HiveField(0)
  final String id;

  @HiveField(1)
  final String deckId;

  @HiveField(2)
  String front;

  @HiveField(3)
  String back;

  @HiveField(4)
  final DateTime createdAt;

  /// Optional user tags for filtering and search.
  @HiveField(5)
  List<String> tags;

  /// Card type stored as an int for Hive compatibility.
  ///
  /// 0 = basic, 1 = reverse, 2 = cloze.
  /// Use [effectiveCardType] to get the [CardType] enum value.
  @HiveField(6)
  int cardType;

  /// Returns the [CardType] enum for this card.
  CardType get effectiveCardType => CardType.fromValue(cardType);

  /// Optional path to an image asset (`assets/images/...`) or a file path.
  @HiveField(7)
  String? imagePath;

  /// Optional path to an audio asset (`assets/audio/...`) or a file path.
  @HiveField(8)
  String? audioPath;
}
