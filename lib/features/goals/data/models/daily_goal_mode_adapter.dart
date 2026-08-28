import 'package:hive/hive.dart';

import 'daily_goal.dart';

/// Hive TypeAdapter for [DailyGoalMode] (typeId 6).
class DailyGoalModeAdapter extends TypeAdapter<DailyGoalMode> {
  @override
  final int typeId = 6;

  @override
  DailyGoalMode read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return DailyGoalMode.cards;
      case 1:
        return DailyGoalMode.minutes;
      default:
        return DailyGoalMode.cards;
    }
  }

  @override
  void write(BinaryWriter writer, DailyGoalMode obj) {
    switch (obj) {
      case DailyGoalMode.cards:
        writer.writeByte(0);
      case DailyGoalMode.minutes:
        writer.writeByte(1);
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DailyGoalModeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
