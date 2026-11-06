// =============================================================================
// FILE: order_item_model.dart
// PURPOSE: Define order line items with snapshot data
// =============================================================================

import 'package:hive/hive.dart';

part 'order_item_model.g.dart';

/// OrderItemModel - Represents a line item in an order
/// 
/// IMPORTANT: This uses SNAPSHOT pattern
/// - itemNameSnapshot: Copy of item name at order time
/// - unitSnapshot: Copy of unit at order time
/// 
/// Why snapshot?
/// - If CeremonyItem name changes later, order history stays correct
/// - Historical data integrity
@HiveType(typeId: 8)
class OrderItemModel extends HiveObject {
  
  /// Foreign key to Order
  @HiveField(0)
  String orderId;
  
  /// Snapshot: Item name at time of order
  /// (Not FK to CeremonyItem - this is intentional)
  @HiveField(1)
  String itemNameSnapshot;
  
  /// Snapshot: Unit at time of order
  @HiveField(2)
  String unitSnapshot;
  
  /// Quantity ordered
  @HiveField(3)
  int quantity;

  OrderItemModel({
    required this.orderId,
    required this.itemNameSnapshot,
    required this.unitSnapshot,
    required this.quantity,
  });

  /// Create from CeremonyItem (takes snapshot)
  factory OrderItemModel.fromItem({
    required String orderId,
    required String itemName,
    required String unit,
    required int quantity,
  }) {
    return OrderItemModel(
      orderId: orderId,
      itemNameSnapshot: itemName,
      unitSnapshot: unit,
      quantity: quantity,
    );
  }

  @override
  String toString() => 'OrderItemModel(order: $orderId, item: $itemNameSnapshot, qty: $quantity $unitSnapshot)';
}
