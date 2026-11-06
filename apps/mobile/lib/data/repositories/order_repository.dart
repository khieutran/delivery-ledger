// =============================================================================
// FILE: order_repository.dart
// PURPOSE: Handle all order data operations (CRUD)
// =============================================================================
//
// UPDATED to work with new schema:
// - Order now links to Customer via customerId (FK)
// - Order now links to CeremonyTemplate via ceremonyTemplateId (FK)
// - OrderItem stores snapshot of items in the order
// =============================================================================

import '../local/database_service.dart';
import '../models/order_model.dart';
import '../models/ceremony_template_model.dart';
import 'customer_repository.dart';
import 'ceremony_template_repository.dart';
import 'order_item_repository.dart';

/// OrderRepository - Handles all order-related data operations
class OrderRepository {
  final DatabaseService _db = DatabaseService.instance;
  final CustomerRepository _customerRepo = CustomerRepository();
  final CeremonyTemplateRepository _templateRepo = CeremonyTemplateRepository();
  final OrderItemRepository _orderItemRepo = OrderItemRepository();

  // =========================================================================
  // CREATE Operations
  // =========================================================================

  /// Save a new order to database
  Future<OrderModel> saveOrder(OrderModel order) async {
    if (order.id == null || order.id!.isEmpty) {
      order = OrderModel(
        id: DatabaseService.generateId(),
        customerId: order.customerId,
        ceremonyTemplateId: order.ceremonyTemplateId,
        snapshotTemplateName: order.snapshotTemplateName,
        ceremonyDate: order.ceremonyDate,
        ceremonyTime: order.ceremonyTime,
        ceremonyAddress: order.ceremonyAddress,
        totalPrice: order.totalPrice,
        discount: order.discount,
        deposit: order.deposit,
        remaining: order.remaining,
        importantNote: order.importantNote,
        status: order.status,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    }
    
    await _db.ordersBox.put(order.id, order);
    print('💾 Saved order: ${order.id}');
    return order;
  }

  /// Create order from template (Staff workflow)
  /// 
  /// This method:
  /// 1. Finds or creates customer
  /// 2. Snapshots template name
  /// 3. Creates order items from template items
  Future<OrderModel> createOrderFromTemplate({
    required String customerName,
    required String customerPhone,
    String? customerAddress,
    required String templateId,
    required DateTime ceremonyDate,
    String ceremonyTime = '',
    required String ceremonyAddress,
    int discount = 0,
    int deposit = 0,
    String importantNote = '',
  }) async {
    // 1. Find or create customer
    final customer = await _customerRepo.findOrCreateCustomer(
      name: customerName,
      phoneNumber: customerPhone,
      address: customerAddress,
    );
    
    // 2. Get template
    final template = await _templateRepo.getCeremonyTemplateById(templateId);
    if (template == null) {
      throw Exception('Template not found: $templateId');
    }
    
    // 3. Calculate prices
    final totalPrice = template.basePrice;
    final remaining = totalPrice - discount - deposit;
    
    // 4. Create order
    final order = OrderModel(
      id: DatabaseService.generateId(),
      customerId: customer.id,
      ceremonyTemplateId: templateId,
      snapshotTemplateName: template.name, // Snapshot!
      ceremonyDate: ceremonyDate,
      ceremonyTime: ceremonyTime,
      ceremonyAddress: ceremonyAddress,
      totalPrice: totalPrice,
      discount: discount,
      deposit: deposit,
      remaining: remaining,
      importantNote: importantNote,
      status: 'pending',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    
    await _db.ordersBox.put(order.id, order);
    
    // 5. Create order items from template
    final templateItems = await _templateRepo.getTemplateItemsWithDetails(templateId);
    await _orderItemRepo.createFromTemplateItems(
      orderId: order.id!,
      templateItemsWithDetails: templateItems,
    );
    
    print('🎉 Created order from template: ${order.id}');
    print('   📋 Template: ${template.name}');
    print('   👤 Customer: ${customer.name}');
    print('   📦 Items: ${templateItems.length}');
    
    return order;
  }

  /// Create order from text paste (Staff workflow)
  /// Items are provided as list of {name, unit, quantity}
  Future<OrderModel> createOrderFromText({
    required String customerName,
    required String customerPhone,
    String? customerAddress,
    required DateTime ceremonyDate,
    String ceremonyTime = '',
    required String ceremonyAddress,
    required int totalPrice,
    int discount = 0,
    int deposit = 0,
    required List<Map<String, dynamic>> items,
    String importantNote = '',
  }) async {
    // 1. Find or create customer
    final customer = await _customerRepo.findOrCreateCustomer(
      name: customerName,
      phoneNumber: customerPhone,
      address: customerAddress,
    );
    
    // 2. Calculate remaining
    final remaining = totalPrice - discount - deposit;
    
    // 3. Create order (no template)
    final order = OrderModel(
      id: DatabaseService.generateId(),
      customerId: customer.id,
      ceremonyTemplateId: null, // No template
      snapshotTemplateName: 'Đơn tùy chỉnh',
      ceremonyDate: ceremonyDate,
      ceremonyTime: ceremonyTime,
      ceremonyAddress: ceremonyAddress,
      totalPrice: totalPrice,
      discount: discount,
      deposit: deposit,
      remaining: remaining,
      importantNote: importantNote,
      status: 'pending',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    
    await _db.ordersBox.put(order.id, order);
    
    // 4. Create order items from text
    await _orderItemRepo.bulkCreate(
      orderId: order.id!,
      items: items,
    );
    
    print('🎉 Created order from text: ${order.id}');
    print('   👤 Customer: ${customer.name}');
    print('   📦 Items: ${items.length}');
    
    return order;
  }

  // =========================================================================
  // READ Operations
  // =========================================================================

  /// Get all orders
  Future<List<OrderModel>> getAllOrders() async {
    return _db.ordersBox.values.toList();
  }

  /// Get order by ID
  Future<OrderModel?> getOrderById(String id) async {
    return _db.ordersBox.get(id);
  }

  /// Get order with full details (customer, items)
  Future<Map<String, dynamic>?> getOrderWithDetails(String orderId) async {
    final order = await getOrderById(orderId);
    if (order == null) return null;
    
    final customer = await _customerRepo.getCustomerById(order.customerId);
    final items = await _orderItemRepo.getOrderItemsForDisplay(orderId);
    
    CeremonyTemplateModel? template;
    if (order.ceremonyTemplateId != null) {
      template = await _templateRepo.getCeremonyTemplateById(
        order.ceremonyTemplateId!,
      );
    }
    
    return {
      'order': order,
      'customer': customer,
      'template': template,
      'items': items,
      'itemCount': items.length,
    };
  }

  /// Get orders for a specific date (ceremony date)
  Future<List<OrderModel>> getOrdersByDate(DateTime date) async {
    final allOrders = _db.ordersBox.values.toList();
    return allOrders.where((order) => _isSameDay(order.ceremonyDate, date)).toList();
  }

  /// Get orders for a date range
  Future<List<OrderModel>> getOrdersByDateRange(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final allOrders = _db.ordersBox.values.toList();
    
    return allOrders.where((order) {
      return order.ceremonyDate.isAfter(startDate.subtract(const Duration(days: 1))) &&
             order.ceremonyDate.isBefore(endDate.add(const Duration(days: 1)));
    }).toList();
  }

  /// Get orders for a specific month
  Future<List<OrderModel>> getOrdersByMonth(int year, int month) async {
    final allOrders = _db.ordersBox.values.toList();
    
    return allOrders.where((order) {
      return order.ceremonyDate.year == year && 
             order.ceremonyDate.month == month;
    }).toList();
  }

  /// Get orders by status
  Future<List<OrderModel>> getOrdersByStatus(String status) async {
    return _db.ordersBox.values
        .where((order) => order.status == status)
        .toList();
  }

  /// Get pending orders (not yet delivered)
  Future<List<OrderModel>> getPendingOrders() async {
    return getOrdersByStatus('pending');
  }

  /// Get delivered orders
  Future<List<OrderModel>> getDeliveredOrders() async {
    return getOrdersByStatus('delivered');
  }

  /// Get orders by customer
  Future<List<OrderModel>> getOrdersByCustomer(String customerId) async {
    return _db.ordersBox.values
        .where((order) => order.customerId == customerId)
        .toList();
  }

  /// Count orders by customer
  Future<int> countOrdersByCustomer(String customerId) async {
    return _db.ordersBox.values
        .where((order) => order.customerId == customerId)
        .length;
  }

  /// Search orders by customer name (need to lookup customer first)
  Future<List<OrderModel>> searchByCustomerName(String query) async {
    final customers = await _customerRepo.searchCustomersByName(query);
    if (customers.isEmpty) return [];
    
    final customerIds = customers.map((c) => c.id).toSet();
    return _db.ordersBox.values
        .where((order) => customerIds.contains(order.customerId))
        .toList();
  }

  // =========================================================================
  // UPDATE Operations
  // =========================================================================

  /// Update an existing order
  Future<OrderModel> updateOrder(OrderModel order) async {
    if (order.id == null) {
      throw ArgumentError('Order phải có ID để cập nhật');
    }
    
    final updatedOrder = OrderModel(
      id: order.id,
      customerId: order.customerId,
      ceremonyTemplateId: order.ceremonyTemplateId,
      snapshotTemplateName: order.snapshotTemplateName,
      ceremonyDate: order.ceremonyDate,
      ceremonyTime: order.ceremonyTime,
      ceremonyAddress: order.ceremonyAddress,
      totalPrice: order.totalPrice,
      discount: order.discount,
      deposit: order.deposit,
      remaining: order.remaining,
      importantNote: order.importantNote,
      status: order.status,
      createdAt: order.createdAt,
      updatedAt: DateTime.now(),
    );
    
    await _db.ordersBox.put(order.id, updatedOrder);
    print('📝 Updated order: ${order.id}');
    return updatedOrder;
  }

  /// Update order status
  Future<OrderModel> updateStatus(String orderId, String newStatus) async {
    final order = await getOrderById(orderId);
    if (order == null) {
      throw ArgumentError('Không tìm thấy order với ID: $orderId');
    }
    
    final updated = OrderModel(
      id: order.id,
      customerId: order.customerId,
      ceremonyTemplateId: order.ceremonyTemplateId,
      snapshotTemplateName: order.snapshotTemplateName,
      ceremonyDate: order.ceremonyDate,
      ceremonyTime: order.ceremonyTime,
      ceremonyAddress: order.ceremonyAddress,
      totalPrice: order.totalPrice,
      discount: order.discount,
      deposit: order.deposit,
      remaining: order.remaining,
      importantNote: order.importantNote,
      status: newStatus,
      createdAt: order.createdAt,
      updatedAt: DateTime.now(),
    );
    
    await _db.ordersBox.put(orderId, updated);
    return updated;
  }

  /// Mark order as delivered
  Future<OrderModel> markAsDelivered(String orderId) async {
    return updateStatus(orderId, 'delivered');
  }

  /// Mark order as cancelled
  Future<OrderModel> markAsCancelled(String orderId) async {
    return updateStatus(orderId, 'cancelled');
  }

  /// Update deposit and recalculate remaining
  Future<OrderModel> updateDeposit(String orderId, int newDeposit) async {
    final order = await getOrderById(orderId);
    if (order == null) {
      throw ArgumentError('Không tìm thấy order với ID: $orderId');
    }
    
    final newRemaining = order.totalPrice - order.discount - newDeposit;
    
    final updated = OrderModel(
      id: order.id,
      customerId: order.customerId,
      ceremonyTemplateId: order.ceremonyTemplateId,
      snapshotTemplateName: order.snapshotTemplateName,
      ceremonyDate: order.ceremonyDate,
      ceremonyTime: order.ceremonyTime,
      ceremonyAddress: order.ceremonyAddress,
      totalPrice: order.totalPrice,
      discount: order.discount,
      deposit: newDeposit,
      remaining: newRemaining,
      importantNote: order.importantNote,
      status: order.status,
      createdAt: order.createdAt,
      updatedAt: DateTime.now(),
    );
    
    await _db.ordersBox.put(orderId, updated);
    return updated;
  }

  // =========================================================================
  // DELETE Operations
  // =========================================================================

  /// Delete an order by ID (also deletes order items)
  Future<void> deleteOrder(String id) async {
    // Delete order items first
    await _orderItemRepo.deleteAllOrderItems(id);
    
    // Delete order
    await _db.ordersBox.delete(id);
    print('🗑️ Deleted order: $id');
  }

  /// Delete all orders
  Future<void> deleteAllOrders() async {
    await _db.ordersBox.clear();
    await _db.orderItemsBox.clear();
    print('🗑️ Deleted all orders');
  }

  // =========================================================================
  // Helper Methods
  // =========================================================================

  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
           date1.month == date2.month &&
           date1.day == date2.day;
  }

  int get orderCount => _db.ordersBox.length;

  bool get hasOrders => _db.ordersBox.isNotEmpty;

  /// Get dates that have orders (for calendar)
  Future<Set<DateTime>> getDatesWithOrders(int year, int month) async {
    final orders = await getOrdersByMonth(year, month);
    
    return orders.map((order) {
      return DateTime(
        order.ceremonyDate.year,
        order.ceremonyDate.month,
        order.ceremonyDate.day,
      );
    }).toSet();
  }

  // =========================================================================
  // STATISTICS
  // =========================================================================

  /// Get total revenue for a month
  Future<int> getMonthlyRevenue(int year, int month) async {
    final orders = await getOrdersByMonth(year, month);
    return orders
        .where((o) => o.status == 'delivered')
        .fold<int>(0, (sum, o) => sum + o.totalPrice);
  }

  /// Get total orders count for a month
  Future<int> getMonthlyOrderCount(int year, int month) async {
    final orders = await getOrdersByMonth(year, month);
    return orders.length;
  }
}
