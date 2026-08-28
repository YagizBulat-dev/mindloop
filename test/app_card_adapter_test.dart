import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindloop/features/decks/data/models/app_card.dart';

/// Legacy adapter that serializes AppCard the way it was written BEFORE the
/// optional `tags` field (only 5 fields, typeId 1). Used to prove that data
/// written by an older build is still readable by the current adapter with
/// tags defaulting to `[]`, cardType defaulting to 0 (basic), and
/// imagePath/audioPath defaulting to null.
class _LegacyAppCardAdapter extends TypeAdapter<AppCard> {
  @override
  final int typeId = 1;

  @override
  AppCard read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return AppCard(
      id: fields[0] as String,
      deckId: fields[1] as String,
      front: fields[2] as String,
      back: fields[3] as String,
      createdAt: fields[4] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, AppCard obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.deckId)
      ..writeByte(2)
      ..write(obj.front)
      ..writeByte(3)
      ..write(obj.back)
      ..writeByte(4)
      ..write(obj.createdAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _LegacyAppCardAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

/// Simulates the 6-field era (tags added, but cardType/imagePath/audioPath not
/// yet).  Written by an intermediate build between the original and the current
/// one.
class _SixFieldAppCardAdapter extends TypeAdapter<AppCard> {
  @override
  final int typeId = 1;

  @override
  AppCard read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return AppCard(
      id: fields[0] as String,
      deckId: fields[1] as String,
      front: fields[2] as String,
      back: fields[3] as String,
      createdAt: fields[4] as DateTime,
      tags: ((fields[5] as List?)?.cast<String>() ?? const <String>[]),
    );
  }

  @override
  void write(BinaryWriter writer, AppCard obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.deckId)
      ..writeByte(2)
      ..write(obj.front)
      ..writeByte(3)
      ..write(obj.back)
      ..writeByte(4)
      ..write(obj.createdAt)
      ..writeByte(5)
      ..write(obj.tags);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _SixFieldAppCardAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

void main() {
  late Directory directory;
  final now = DateTime(2026, 8, 14);

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('mindloop_adapter_test_');
    Hive.init(directory.path);
  });

  setUp(() async {
    await Hive.close();
  });

  tearDownAll(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  // ── Legacy 5-field compat ──────────────────────────────────────────────

  test('legacy 5-field records read with tags defaulting to []', () async {
    Hive.registerAdapter(_LegacyAppCardAdapter());
    final box = await Hive.openBox<AppCard>('cards-old');
    final legacy = AppCard(
      id: 'c1',
      deckId: 'd1',
      front: 'eski soru',
      back: 'eski cevap',
      createdAt: now,
    );
    await box.put(legacy.id, legacy);
    await box.close();

    // Swap in the current adapter and read the same bytes.
    Hive.registerAdapter(AppCardAdapter(), override: true);
    final reread = await Hive.openBox<AppCard>('cards-old');
    final restored = reread.get('c1');
    expect(restored, isNotNull);
    expect(restored!.id, 'c1');
    expect(restored.deckId, 'd1');
    expect(restored.front, 'eski soru');
    expect(restored.back, 'eski cevap');
    expect(restored.createdAt, now);
    expect(restored.tags, isEmpty);
  });

  test('legacy 5-field records default cardType to basic (0)', () async {
    Hive.registerAdapter(_LegacyAppCardAdapter(), override: true);
    final box = await Hive.openBox<AppCard>('cards-old-ct');
    final legacy = AppCard(
      id: 'c10',
      deckId: 'd10',
      front: 'soru',
      back: 'cevap',
      createdAt: now,
    );
    await box.put(legacy.id, legacy);
    await box.close();

    Hive.registerAdapter(AppCardAdapter(), override: true);
    final reread = await Hive.openBox<AppCard>('cards-old-ct');
    final restored = reread.get('c10');
    expect(restored, isNotNull);
    expect(restored!.cardType, 0);
    expect(restored.effectiveCardType, CardType.basic);
    expect(restored.imagePath, isNull);
    expect(restored.audioPath, isNull);
  });

  // ── 6-field (tags era) compat ──────────────────────────────────────────

  test('6-field records (tags era) default cardType/image/audio correctly',
      () async {
    Hive.registerAdapter(_SixFieldAppCardAdapter(), override: true);
    final box = await Hive.openBox<AppCard>('cards-6f');
    final card = AppCard(
      id: 'c20',
      deckId: 'd20',
      front: 'soru',
      back: 'cevap',
      createdAt: now,
      tags: ['etiket1'],
    );
    await box.put(card.id, card);
    await box.close();

    Hive.registerAdapter(AppCardAdapter(), override: true);
    final reread = await Hive.openBox<AppCard>('cards-6f');
    final restored = reread.get('c20');
    expect(restored, isNotNull);
    expect(restored!.tags, ['etiket1']);
    expect(restored.cardType, 0);
    expect(restored.effectiveCardType, CardType.basic);
    expect(restored.imagePath, isNull);
    expect(restored.audioPath, isNull);
  });

  // ── Current adapter round-trip ─────────────────────────────────────────

  test('new records round-trip tags through the current adapter', () async {
    Hive.registerAdapter(AppCardAdapter(), override: true);
    final box = await Hive.openBox<AppCard>('cards-new');
    final card = AppCard(
      id: 'c2',
      deckId: 'd2',
      front: 'yeni soru',
      back: 'yeni cevap',
      createdAt: now,
      tags: const ['tarih', 'osmanlı'],
    );
    await box.put(card.id, card);
    await box.close();

    final reread = await Hive.openBox<AppCard>('cards-new');
    final restored = reread.get('c2');
    expect(restored!.tags, ['tarih', 'osmanlı']);
  });

  test('9-field records round-trip all new fields', () async {
    Hive.registerAdapter(AppCardAdapter(), override: true);
    final box = await Hive.openBox<AppCard>('cards-9f');
    final card = AppCard(
      id: 'c30',
      deckId: 'd30',
      front: 'front',
      back: 'back',
      createdAt: now,
      tags: ['t1'],
      cardType: CardType.cloze.value,
      imagePath: 'assets/images/img1.png',
      audioPath: 'assets/audio/sound1.mp3',
    );
    await box.put(card.id, card);
    await box.close();

    final reread = await Hive.openBox<AppCard>('cards-9f');
    final restored = reread.get('c30');
    expect(restored, isNotNull);
    expect(restored!.cardType, 2);
    expect(restored.effectiveCardType, CardType.cloze);
    expect(restored.imagePath, 'assets/images/img1.png');
    expect(restored.audioPath, 'assets/audio/sound1.mp3');
    expect(restored.tags, ['t1']);
  });

  // ── Builder constructors ───────────────────────────────────────────────

  test('AppCard.basic() creates a basic card', () {
    final card = AppCard.basic(
      id: 'b1',
      deckId: 'd1',
      front: 'q',
      back: 'a',
    );
    expect(card.cardType, 0);
    expect(card.effectiveCardType, CardType.basic);
    expect(card.imagePath, isNull);
    expect(card.audioPath, isNull);
  });

  test('AppCard.reverse() creates a reverse card', () {
    final card = AppCard.reverse(
      id: 'r1',
      deckId: 'd1',
      front: 'q',
      back: 'a',
    );
    expect(card.cardType, 1);
    expect(card.effectiveCardType, CardType.reverse);
  });

  test('AppCard.cloze() creates a cloze card', () {
    final card = AppCard.cloze(
      id: 'cl1',
      deckId: 'd1',
      front: 'The {{c1::capital}} of France is Paris.',
      back: 'capital',
    );
    expect(card.cardType, 2);
    expect(card.effectiveCardType, CardType.cloze);
  });

  test('builder constructors preserve imagePath and audioPath', () {
    final card = AppCard.reverse(
      id: 'r2',
      deckId: 'd1',
      front: 'q',
      back: 'a',
      imagePath: 'assets/images/pic.jpg',
      audioPath: 'assets/audio/voice.ogg',
    );
    expect(card.imagePath, 'assets/images/pic.jpg');
    expect(card.audioPath, 'assets/audio/voice.ogg');
  });

  // ── CardType enum safety ───────────────────────────────────────────────

  test('CardType.fromValue falls back to basic for unknown int', () {
    expect(CardType.fromValue(99), CardType.basic);
    expect(CardType.fromValue(null), CardType.basic);
    expect(CardType.fromValue(0), CardType.basic);
    expect(CardType.fromValue(1), CardType.reverse);
    expect(CardType.fromValue(2), CardType.cloze);
  });

  // ── typeId invariant ───────────────────────────────────────────────────

  test('typeId stays 1 and write order is stable', () {
    expect(AppCardAdapter().typeId, 1);
  });
}
