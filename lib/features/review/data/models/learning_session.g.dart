// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'learning_session.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class LearningSessionAdapter extends TypeAdapter<LearningSession> {
  @override
  final int typeId = 5;

  @override
  LearningSession read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return LearningSession(
      id: fields[0] as String,
      mode: fields[1] as SessionMode,
      startedAt: fields[2] as DateTime,
      endedAt: fields[3] as DateTime,
      plannedCount: fields[4] as int,
      completedCount: fields[5] as int,
      qualityCounts: (fields[6] as List).cast<int>(),
      durationSeconds: fields[7] as int,
      earlyExit: fields[8] as bool,
      completed: fields[9] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, LearningSession obj) {
    writer
      ..writeByte(10)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.mode)
      ..writeByte(2)
      ..write(obj.startedAt)
      ..writeByte(3)
      ..write(obj.endedAt)
      ..writeByte(4)
      ..write(obj.plannedCount)
      ..writeByte(5)
      ..write(obj.completedCount)
      ..writeByte(6)
      ..write(obj.qualityCounts)
      ..writeByte(7)
      ..write(obj.durationSeconds)
      ..writeByte(8)
      ..write(obj.earlyExit)
      ..writeByte(9)
      ..write(obj.completed);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LearningSessionAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
