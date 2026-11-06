// =============================================================================
// FILE: order_item_repository.dart
// PURPOSE: Handle OrderItem data operations (CRUD)
// =============================================================================
//
// ORDER_ITEM TABLE:
// - Stores snapshot of items in an order
// - Preserves historical data even if master items change
// - Links to Order via orderId (FK)
// =============================================================================

import '../local/database_service.dart';
import '../models/order_item_model.dart';
import '../models/ceremony_item_model.dart';
import '../models/ceremony_template_item_model.dart';

/// OrderItemRepository - Handles order item data operations
class OrderItemRepository {
  final DatabaseService _db = DatabaseService.instance;

  // =========================================================================
  // CREATE Operations
  // =========================================================================

  /// Save an order item
  Future<OrderItemModel> saveOrderItem(OrderItemModel item) async {
    // Generate key: orderId_itemName (simplified)
    final key = '${item.orderId}_${item.itemNameSnapshot.hashCode}';
    
    await _db.orderItemsBox.put(key, item);
    print('💾 Saved order item: ${item.itemNameSnapshot}');
    return item;
  }

  /// Create order item from ceremony item (snapshot)
  Future<OrderItemModel> createFromCeremonyItem({
    required String orderId,
    required CeremonyItemModel item,
    required int quantity,
  }) async {
    final orderItem = OrderItemModel(
      orderId: orderId,
      itemNameSnapshot: item.name,
      unitSnapshot: item.unit,
      quantity: quantity,
    );
    
    return saveOrderItem(orderItem);
  }

  /// Create order items from template items
  /// This "snapshots" all items from a template into an order
  Future<List<OrderItemModel>> createFromTemplateItems({
    required String orderId,
    required List<Map<String, dynamic>> templateItemsWithDetails,
  }) async {
    final orderItems = <OrderItemModel>[];
    
    for (final data in templateItemsWithDetails) {
      final item = data['item'] as CeremonyItemModel;
      final templateItem = data['templateItem'] as CeremonyTemplateItemModel;
      
      final orderItem = OrderItemModel(
        orderId: orderId,
        itemNameSnapshot: item.name,
        unitSnapshot: item.unit,
        quantity: templateItem.quantity,
      );
      
      await saveOrderItem(orderItem);
      orderItems.add(orderItem);
    }
    
    print('📋 Created ${orderItems.length} order items for order: $orderId');
    return orderItems;
  }

  /// Bulk create order items
  Future<List<OrderItemModel>> bulkCreate({
    required String orderId,
    required List<Map<String, dynamic>> items,
  }) async {
    final orderItems = <OrderItemModel>[];
    
    for (final data in items) {
      final orderItem = OrderItemModel(
        orderId: orderId,
        itemNameSnapshot: data['name'] as String,
        unitSnapshot: data['unit'] as String,
        quantity: data['quantity'] as int,
      );
      
      await saveOrderItem(orderItem);
      orderItems.add(orderItem);
    }
    
    return orderItems;
  }

  // =========================================================================
  // READ Operations
  // =========================================================================

  /// Get all order items for an order
  Future<List<OrderItemModel>> getOrderItems(String orderId) async {
    return _db.orderItemsBox.values
        .where((item) => item.orderId == orderId)
        .toList();
  }

  /// Get order items as display list
  Future<List<Map<String, dynamic>>> getOrderItemsForDisplay(
    String orderId,
  ) async {
    final items = await getOrderItems(orderId);
    
    return items.map((item) => {
      'name': item.itemNameSnapshot,
      'unit': item.unitSnapshot,
      'quantity': item.quantity,
      'display': '${item.itemNameSnapshot} x${item.quantity} ${item.unitSnapshot}',
    }).toList();
  }

  /// Get total item count for an order
  Future<int> getOrderItemCount(String orderId) async {
    return _db.orderItemsBox.values
        .where((item) => item.orderId == orderId)
        .length;
  }

  // =========================================================================
  // UPDATE Operations
  // =========================================================================

  /// Update order item quantity
  Future<OrderItemModel> updateQuantity({
    required String orderId,
    required String itemNameSnapshot,
    required int newQuantity,
  }) async {
    final items = await getOrderItems(orderId);
    final item = items.firstWhere(
      (i) => i.itemNameSnapshot == itemNameSnapshot,
      orElse: () => throw Exception('Item not found'),
    );
    
    final updated = OrderItemModel(
      orderId: orderId,
      itemNameSnapshot: item.itemNameSnapshot,
      unitSnapshot: item.unitSnapshot,
      quantity: newQuantity,
    );
    
    final key = '${orderId}_${itemNameSnapshot.hashCode}';
    await _db.orderItemsBox.put(key, updated);
    return updated;
  }

  // =========================================================================
  // DELETE Operations
  // =========================================================================

  /// Delete a specific order item
  Future<void> deleteOrderItem({
    required String orderId,
    required String itemNameSnapshot,
  }) async {
    final key = '${orderId}_${itemNameSnapshot.hashCode}';
    await _db.orderItemsBox.delete(key);
    print('🗑️ Deleted order item: $itemNameSnapshot');
  }

  /// Delete all items for an order
  Future<void> deleteAllOrderItems(String orderId) async {
    final items = await getOrderItems(orderId);
    
    for (final item in items) {
      final key = '${orderId}_${item.itemNameSnapshot.hashCode}';
      await _db.orderItemsBox.delete(key);
    }
    
    print('🗑️ Deleted all items for order: $orderId');
  }
}
