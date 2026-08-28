// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'learning_goal.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class LearningGoalAdapter extends TypeAdapter<LearningGoal> {
  @override
  final int typeId = 4;

  @override
  LearningGoal read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return LearningGoal(
      id: fields[0] as String,
      title: fields[1] as String,
      examDate: fields[2] as DateTime,
      deckIds: (fields[3] as List).cast<String>(),
      tags: (fields[4] as List).cast<String>(),
      createdAt: fields[5] as DateTime,
      archived: fields[6] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, LearningGoal obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.examDate)
      ..writeByte(3)
      ..write(obj.deckIds)
      ..writeByte(4)
      ..write(obj.tags)
      ..writeByte(5)
      ..write(obj.createdAt)
      ..writeByte(6)
      ..write(obj.archived);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LearningGoalAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
