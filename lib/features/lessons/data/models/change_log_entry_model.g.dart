// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'change_log_entry_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ChangeLogEntryModelAdapter extends TypeAdapter<ChangeLogEntryModel> {
  @override
  final int typeId = 1;

  @override
  ChangeLogEntryModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (int i = 0; i < numOfFields; i++) {
      final key = reader.readByte();
      final value = reader.read();
      fields[key] = value;
    }
    return ChangeLogEntryModel(
      id: fields[0] as String,
      entityId: fields[1] as String,
      operationIndex: fields[2] as int,
      timestamp: fields[3] as int,
      synced: fields[4] as bool,
      payload: fields[5] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, ChangeLogEntryModel obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.entityId)
      ..writeByte(2)
      ..write(obj.operationIndex)
      ..writeByte(3)
      ..write(obj.timestamp)
      ..writeByte(4)
      ..write(obj.synced)
      ..writeByte(5)
      ..write(obj.payload);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChangeLogEntryModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
