// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ceremony_template_item_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class CeremonyTemplateItemModelAdapter
    extends TypeAdapter<CeremonyTemplateItemModel> {
  @override
  final int typeId = 7;

  @override
  CeremonyTemplateItemModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CeremonyTemplateItemModel(
      ceremonyItemId: fields[0] as String,
      ceremonyTemplateId: fields[1] as String,
      quantity: fields[2] as int,
      noteOverride: fields[3] as String?,
      sortOrder: fields[4] as int,
    );
  }

  @override
  void write(BinaryWriter writer, CeremonyTemplateItemModel obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.ceremonyItemId)
      ..writeByte(1)
      ..write(obj.ceremonyTemplateId)
      ..writeByte(2)
      ..write(obj.quantity)
      ..writeByte(3)
      ..write(obj.noteOverride)
      ..writeByte(4)
      ..write(obj.sortOrder);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CeremonyTemplateItemModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
