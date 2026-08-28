// GENERATED CODE - DO NOT MODIFY BY HAND
// Patched for backward compatibility: reads gracefully handle old records
// that were written without fields 6-7 (snoozedUntil, isManuallyMarkedHard).

part of 'card_review_state.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class CardReviewStateAdapter extends TypeAdapter<CardReviewState> {
  @override
  final int typeId = 2;

  @override
  CardReviewState read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CardReviewState(
      cardId: fields[0] as String,
      easeFactor: (fields[1] as num?)?.toDouble() ?? 2.5,
      intervalDays: (fields[2] as int?) ?? 0,
      repetitions: (fields[3] as int?) ?? 0,
      nextReviewDate: fields[4] as DateTime,
      lastReviewedAt: fields[5] as DateTime?,
      snoozedUntil: fields[6] as DateTime?,
      isManuallyMarkedHard: (fields[7] as bool?) ?? false,
    );
  }

  @override
  void write(BinaryWriter writer, CardReviewState obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.cardId)
      ..writeByte(1)
      ..write(obj.easeFactor)
      ..writeByte(2)
      ..write(obj.intervalDays)
      ..writeByte(3)
      ..write(obj.repetitions)
      ..writeByte(4)
      ..write(obj.nextReviewDate)
      ..writeByte(5)
      ..write(obj.lastReviewedAt)
      ..writeByte(6)
      ..write(obj.snoozedUntil)
      ..writeByte(7)
      ..write(obj.isManuallyMarkedHard);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CardReviewStateAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
