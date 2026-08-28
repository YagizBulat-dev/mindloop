import 'package:hive/hive.dart';

import 'learning_session.dart';

/// Hive TypeAdapter for [SessionMode] (typeId 7).
class SessionModeAdapter extends TypeAdapter<SessionMode> {
  @override
  final int typeId = 7;

  @override
  SessionMode read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return SessionMode.normal;
      case 1:
        return SessionMode.quick;
      case 2:
        return SessionMode.rescue;
      case 3:
        return SessionMode.exam;
      case 4:
        return SessionMode.autopilot;
      default:
        return SessionMode.normal;
    }
  }

  @override
  void write(BinaryWriter writer, SessionMode obj) {
    switch (obj) {
      case SessionMode.normal:
        writer.writeByte(0);
      case SessionMode.quick:
        writer.writeByte(1);
      case SessionMode.rescue:
        writer.writeByte(2);
      case SessionMode.exam:
        writer.writeByte(3);
      case SessionMode.autopilot:
        writer.writeByte(4);
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SessionModeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
