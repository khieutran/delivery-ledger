// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ceremony_template_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class CeremonyTemplateModelAdapter extends TypeAdapter<CeremonyTemplateModel> {
  @override
  final int typeId = 6;

  @override
  CeremonyTemplateModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CeremonyTemplateModel(
      id: fields[0] as String,
      name: fields[1] as String,
      type: fields[2] as String,
      target: fields[3] as String?,
      description: fields[4] as String?,
      basePrice: fields[5] as int,
      isActive: fields[6] as bool,
      createdAt: fields[7] as DateTime?,
      updatedAt: fields[8] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, CeremonyTemplateModel obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.type)
      ..writeByte(3)
      ..write(obj.target)
      ..writeByte(4)
      ..write(obj.description)
      ..writeByte(5)
      ..write(obj.basePrice)
      ..writeByte(6)
      ..write(obj.isActive)
      ..writeByte(7)
      ..write(obj.createdAt)
      ..writeByte(8)
      ..write(obj.updatedAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CeremonyTemplateModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
