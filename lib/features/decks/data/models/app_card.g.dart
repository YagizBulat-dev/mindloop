// GENERATED CODE - DO NOT MODIFY BY HAND
// Patched for backward compatibility: reads gracefully handle old records
// that were written without fields 5-8.

part of 'app_card.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class AppCardAdapter extends TypeAdapter<AppCard> {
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
      // Backward compat: tags (field 5) may be missing in pre-tagging data.
      tags: ((fields[5] as List?)?.cast<String>() ?? const <String>[]),
      // Backward compat: cardType (field 6) may be missing in pre-v2 data.
      cardType: (fields[6] as int?) ?? 0,
      imagePath: fields[7] as String?,
      audioPath: fields[8] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, AppCard obj) {
    writer
      ..writeByte(9)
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
      ..write(obj.tags)
      ..writeByte(6)
      ..write(obj.cardType)
      ..writeByte(7)
      ..write(obj.imagePath)
      ..writeByte(8)
      ..write(obj.audioPath);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppCardAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
