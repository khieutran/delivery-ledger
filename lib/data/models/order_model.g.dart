// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class OrderModelAdapter extends TypeAdapter<OrderModel> {
  @override
  final int typeId = 0;

  @override
  OrderModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return OrderModel(
      id: fields[0] as String?,
      customerId: fields[1] as String,
      ceremonyTemplateId: fields[2] as String?,
      snapshotTemplateName: fields[3] as String,
      ceremonyDate: fields[4] as DateTime,
      ceremonyTime: fields[5] as String,
      ceremonyAddress: fields[6] as String,
      importantNote: fields[7] as String,
      totalPrice: fields[8] as int,
      discount: fields[9] as int,
      deposit: fields[10] as int,
      remaining: fields[11] as int?,
      status: fields[12] as String,
      createdAt: fields[13] as DateTime?,
      updatedAt: fields[14] as DateTime?,
      snapshotCustomerName: fields[15] as String?,
      snapshotPhoneNumber: fields[16] as String?,
      rawText: fields[17] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, OrderModel obj) {
    writer
      ..writeByte(18)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.customerId)
      ..writeByte(2)
      ..write(obj.ceremonyTemplateId)
      ..writeByte(3)
      ..write(obj.snapshotTemplateName)
      ..writeByte(4)
      ..write(obj.ceremonyDate)
      ..writeByte(5)
      ..write(obj.ceremonyTime)
      ..writeByte(6)
      ..write(obj.ceremonyAddress)
      ..writeByte(7)
      ..write(obj.importantNote)
      ..writeByte(8)
      ..write(obj.totalPrice)
      ..writeByte(9)
      ..write(obj.discount)
      ..writeByte(10)
      ..write(obj.deposit)
      ..writeByte(11)
      ..write(obj.remaining)
      ..writeByte(12)
      ..write(obj.status)
      ..writeByte(13)
      ..write(obj.createdAt)
      ..writeByte(14)
      ..write(obj.updatedAt)
      ..writeByte(15)
      ..write(obj.snapshotCustomerName)
      ..writeByte(16)
      ..write(obj.snapshotPhoneNumber)
      ..writeByte(17)
      ..write(obj.rawText);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OrderModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
