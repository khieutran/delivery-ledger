// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'delivery_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class DeliveryModelAdapter extends TypeAdapter<DeliveryModel> {
  @override
  final int typeId = 1;

  @override
  DeliveryModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return DeliveryModel(
      orderId: fields[0] as String,
      userId: fields[1] as String,
      deliveryDate: fields[2] as DateTime,
      orderSequence: fields[3] as int,
      distanceKm: fields[4] as double,
      typeDelivery: fields[5] as String,
      orderFee: fields[6] as int?,
      distanceFee: fields[7] as int?,
      tip: fields[8] as int,
      totalIncome: fields[9] as int?,
      status: fields[10] as String,
      startedAt: fields[11] as DateTime?,
      completedAt: fields[12] as DateTime?,
      snapshotCustomerName: fields[13] as String?,
      snapshotTemplateName: fields[14] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, DeliveryModel obj) {
    writer
      ..writeByte(15)
      ..writeByte(0)
      ..write(obj.orderId)
      ..writeByte(1)
      ..write(obj.userId)
      ..writeByte(2)
      ..write(obj.deliveryDate)
      ..writeByte(3)
      ..write(obj.orderSequence)
      ..writeByte(4)
      ..write(obj.distanceKm)
      ..writeByte(5)
      ..write(obj.typeDelivery)
      ..writeByte(6)
      ..write(obj.orderFee)
      ..writeByte(7)
      ..write(obj.distanceFee)
      ..writeByte(8)
      ..write(obj.tip)
      ..writeByte(9)
      ..write(obj.totalIncome)
      ..writeByte(10)
      ..write(obj.status)
      ..writeByte(11)
      ..write(obj.startedAt)
      ..writeByte(12)
      ..write(obj.completedAt)
      ..writeByte(13)
      ..write(obj.snapshotCustomerName)
      ..writeByte(14)
      ..write(obj.snapshotTemplateName);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeliveryModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
