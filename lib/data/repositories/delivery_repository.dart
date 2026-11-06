// =============================================================================
// FILE: delivery_repository.dart
// PURPOSE: Handle all delivery data operations (CRUD)
// =============================================================================
//
// UPDATED to work with new schema:
// - Delivery uses orderId as PK (1:1 with Order)
// - Delivery links to User via userId (FK) - who delivers
// - Added typeDelivery, status, startedAt, completedAt
// =============================================================================

import '../local/database_service.dart';
import '../models/delivery_model.dart';
import '../../core/utils/fee_calculator.dart';
import 'order_repository.dart';
import 'user_repository.dart';

/// DeliveryRepository - Handles all delivery-related data operations
class DeliveryRepository {
  final DatabaseService _db = DatabaseService.instance;
  final OrderRepository _orderRepo = OrderRepository();
  final UserRepository _userRepo = UserRepository();

  // =========================================================================
  // CREATE Operations
  // =========================================================================

  /// Create a new delivery record (when Staff starts delivery)
  Future<DeliveryModel> createDelivery({
    required String orderId,
    required String userId,
    required DateTime deliveryDate,
    String typeDelivery = 'standard',
    required double distanceKm,
    int tip = 0,
    String? snapshotCustomerName,
    String? snapshotTemplateName,
  }) async {
    // Get today's deliveries to determine sequence
    final todayDeliveries = await getDeliveriesByDate(deliveryDate);
    final orderSequence = todayDeliveries.length + 1;
    
    // Calculate fees
    final orderFee = _calculateOrderFee(orderSequence);
    final distanceFee = _calculateDistanceFee(distanceKm);
    final totalIncome = orderFee + distanceFee + tip;
    
    final delivery = DeliveryModel(
      orderId: orderId, // PK
      snapshotCustomerName: snapshotCustomerName,
      snapshotTemplateName: snapshotTemplateName,
      userId: userId,
      deliveryDate: deliveryDate,
      typeDelivery: typeDelivery,
      orderSequence: orderSequence,
      distanceKm: distanceKm,
      orderFee: orderFee,
      distanceFee: distanceFee,
      tip: tip,
      totalIncome: totalIncome,
      status: 'pending',
      startedAt: null,
      completedAt: null,
    );
    
    await _db.deliveriesBox.put(orderId, delivery);
    
    print('🚚 Created delivery for order: $orderId');
    print('   📍 Sequence: #$orderSequence');
    print('   💰 Order fee: $orderFee');
    print('   🛣️ Distance fee: $distanceFee ($distanceKm km)');
    
    return delivery;
  }

  /// Start delivery (Staff clicks "Bắt đầu giao")
  Future<DeliveryModel> startDelivery(String orderId) async {
    final delivery = await getDeliveryByOrderId(orderId);
    if (delivery == null) {
      throw Exception('Delivery not found for order: $orderId');
    }
    
    final updated = DeliveryModel(
      orderId: delivery.orderId,
      snapshotCustomerName: delivery.snapshotCustomerName,
      snapshotTemplateName: delivery.snapshotTemplateName,
      userId: delivery.userId,
      deliveryDate: delivery.deliveryDate,
      typeDelivery: delivery.typeDelivery,
      orderSequence: delivery.orderSequence,
      distanceKm: delivery.distanceKm,
      orderFee: delivery.orderFee,
      distanceFee: delivery.distanceFee,
      tip: delivery.tip,
      totalIncome: delivery.totalIncome,
      status: 'in_progress',
      startedAt: DateTime.now(),
      completedAt: null,
    );
    
    await _db.deliveriesBox.put(orderId, updated);
    print('🏃 Started delivery: $orderId');
    return updated;
  }

  /// Complete delivery (Staff clicks "Hoàn thành")
  Future<DeliveryModel> completeDelivery(String orderId, {int? tip}) async {
    final delivery = await getDeliveryByOrderId(orderId);
    if (delivery == null) {
      throw Exception('Delivery not found for order: $orderId');
    }
    
    // Update tip if provided
    final newTip = tip ?? delivery.tip;
    final newTotalIncome = delivery.orderFee + delivery.distanceFee + newTip;
    
    final updated = DeliveryModel(
      orderId: delivery.orderId,
      snapshotCustomerName: delivery.snapshotCustomerName,
      snapshotTemplateName: delivery.snapshotTemplateName,
      userId: delivery.userId,
      deliveryDate: delivery.deliveryDate,
      typeDelivery: delivery.typeDelivery,
      orderSequence: delivery.orderSequence,
      distanceKm: delivery.distanceKm,
      orderFee: delivery.orderFee,
      distanceFee: delivery.distanceFee,
      tip: newTip,
      totalIncome: newTotalIncome,
      status: 'completed',
      startedAt: delivery.startedAt,
      completedAt: DateTime.now(),
    );
    
    await _db.deliveriesBox.put(orderId, updated);
    
    // Also mark order as delivered
    await _orderRepo.markAsDelivered(orderId);
    
    print('✅ Completed delivery: $orderId');
    print('   💵 Total income: $newTotalIncome');
    return updated;
  }

  /// Số thứ tự của đơn sắp hoàn thành trong ngày.
  /// Tính theo đơn đã hoàn thành, nên đơn bị hủy không chiếm chỗ "đơn đầu".
  Future<int> getNextOrderSequence(DateTime date) async {
    final deliveries = await getDeliveriesByDate(date);
    return deliveries.where((d) => d.status == 'completed').length + 1;
  }

  /// Complete delivery with distance (creates delivery if not exists)
  /// Used when completing directly from DetailDeliveryScreen
  Future<DeliveryModel> completeDeliveryWithDistance({
    required String orderId,
    required String userId,
    required DateTime deliveryDate,
    required double distanceKm,
    int tip = 0,
    String typeDelivery = 'standard',
    String? snapshotCustomerName,
    String? snapshotTemplateName,
  }) async {
    final existing = await getDeliveryByOrderId(orderId);

    // Đơn đã hoàn thành thì giữ nguyên, tránh tính tiền hai lần
    if (existing != null && existing.status == 'completed') return existing;

    final sequence = await getNextOrderSequence(deliveryDate);
    final orderFee = _calculateOrderFee(sequence);
    final distanceFee = _calculateDistanceFee(distanceKm);
    final now = DateTime.now();

    final delivery = DeliveryModel(
      orderId: orderId,
      userId: existing?.userId ?? userId,
      deliveryDate: deliveryDate,
      typeDelivery: existing?.typeDelivery ?? typeDelivery,
      orderSequence: sequence,
      distanceKm: distanceKm,
      orderFee: orderFee,
      distanceFee: distanceFee,
      tip: tip,
      totalIncome: orderFee + distanceFee + tip,
      status: 'completed',
      startedAt: existing?.startedAt ?? now,
      completedAt: now,
      snapshotCustomerName: existing?.snapshotCustomerName ?? snapshotCustomerName,
      snapshotTemplateName: existing?.snapshotTemplateName ?? snapshotTemplateName,
    );

    await _db.deliveriesBox.put(orderId, delivery);

    // Mark order as delivered
    await _orderRepo.markAsDelivered(orderId);

    print('✅ Completed delivery with distance: $orderId');
    print('   🛣️ Distance: $distanceKm km');
    print('   💵 Total income: ${delivery.totalIncome}');
    return delivery;
  }

  // =========================================================================
  // READ Operations
  // =========================================================================

  /// Get all deliveries
  Future<List<DeliveryModel>> getAllDeliveries() async {
    return _db.deliveriesBox.values.toList();
  }

  /// Get delivery by order ID (PK)
  Future<DeliveryModel?> getDeliveryByOrderId(String orderId) async {
    return _db.deliveriesBox.get(orderId);
  }

  /// Get deliveries for a specific date
  Future<List<DeliveryModel>> getDeliveriesByDate(DateTime date) async {
    final allDeliveries = _db.deliveriesBox.values.toList();
    
    return allDeliveries.where((d) => _isSameDay(d.deliveryDate, date)).toList()
      ..sort((a, b) => a.orderSequence.compareTo(b.orderSequence));
  }

  /// Get deliveries by user (staff member)
  Future<List<DeliveryModel>> getDeliveriesByUser(String userId) async {
    return _db.deliveriesBox.values
        .where((d) => d.userId == userId)
        .toList();
  }

  /// Get deliveries by user for a specific date
  Future<List<DeliveryModel>> getDeliveriesByUserAndDate(
    String userId,
    DateTime date,
  ) async {
    return _db.deliveriesBox.values
        .where((d) => d.userId == userId && _isSameDay(d.deliveryDate, date))
        .toList()
      ..sort((a, b) => a.orderSequence.compareTo(b.orderSequence));
  }

  /// Get deliveries for a specific month
  Future<List<DeliveryModel>> getDeliveriesByMonth(int year, int month) async {
    return _db.deliveriesBox.values
        .where((d) => d.deliveryDate.year == year && d.deliveryDate.month == month)
        .toList()
      ..sort((a, b) => a.deliveryDate.compareTo(b.deliveryDate));
  }

  /// Get deliveries by user for a month
  Future<List<DeliveryModel>> getDeliveriesByUserAndMonth(
    String userId,
    int year,
    int month,
  ) async {
    return _db.deliveriesBox.values
        .where((d) =>
            d.userId == userId &&
            d.deliveryDate.year == year &&
            d.deliveryDate.month == month)
        .toList()
      ..sort((a, b) => a.deliveryDate.compareTo(b.deliveryDate));
  }

  /// Get deliveries by status
  Future<List<DeliveryModel>> getDeliveriesByStatus(String status) async {
    return _db.deliveriesBox.values
        .where((d) => d.status == status)
        .toList();
  }

  /// Get pending deliveries for today
  Future<List<DeliveryModel>> getTodayPendingDeliveries() async {
    final today = DateTime.now();
    return _db.deliveriesBox.values
        .where((d) =>
            _isSameDay(d.deliveryDate, today) &&
            (d.status == 'pending' || d.status == 'in_progress'))
        .toList()
      ..sort((a, b) => a.orderSequence.compareTo(b.orderSequence));
  }

  /// Get delivery with full details (order, user)
  Future<Map<String, dynamic>?> getDeliveryWithDetails(String orderId) async {
    final delivery = await getDeliveryByOrderId(orderId);
    if (delivery == null) return null;
    
    final order = await _orderRepo.getOrderById(orderId);
    final user = await _userRepo.getUserById(delivery.userId);
    
    return {
      'delivery': delivery,
      'order': order,
      'user': user,
    };
  }

  // =========================================================================
  // UPDATE Operations
  // =========================================================================

  /// Update delivery tip
  Future<DeliveryModel> updateTip(String orderId, int newTip) async {
    final delivery = await getDeliveryByOrderId(orderId);
    if (delivery == null) {
      throw Exception('Delivery not found: $orderId');
    }
    
    final newTotalIncome = delivery.orderFee + delivery.distanceFee + newTip;
    
    final updated = DeliveryModel(
      orderId: delivery.orderId,
      snapshotCustomerName: delivery.snapshotCustomerName,
      snapshotTemplateName: delivery.snapshotTemplateName,
      userId: delivery.userId,
      deliveryDate: delivery.deliveryDate,
      typeDelivery: delivery.typeDelivery,
      orderSequence: delivery.orderSequence,
      distanceKm: delivery.distanceKm,
      orderFee: delivery.orderFee,
      distanceFee: delivery.distanceFee,
      tip: newTip,
      totalIncome: newTotalIncome,
      status: delivery.status,
      startedAt: delivery.startedAt,
      completedAt: delivery.completedAt,
    );
    
    await _db.deliveriesBox.put(orderId, updated);
    return updated;
  }

  /// Update distance (recalculates fee)
  Future<DeliveryModel> updateDistance(String orderId, double newDistance) async {
    final delivery = await getDeliveryByOrderId(orderId);
    if (delivery == null) {
      throw Exception('Delivery not found: $orderId');
    }
    
    final newDistanceFee = _calculateDistanceFee(newDistance);
    final newTotalIncome = delivery.orderFee + newDistanceFee + delivery.tip;
    
    final updated = DeliveryModel(
      orderId: delivery.orderId,
      snapshotCustomerName: delivery.snapshotCustomerName,
      snapshotTemplateName: delivery.snapshotTemplateName,
      userId: delivery.userId,
      deliveryDate: delivery.deliveryDate,
      typeDelivery: delivery.typeDelivery,
      orderSequence: delivery.orderSequence,
      distanceKm: newDistance,
      orderFee: delivery.orderFee,
      distanceFee: newDistanceFee,
      tip: delivery.tip,
      totalIncome: newTotalIncome,
      status: delivery.status,
      startedAt: delivery.startedAt,
      completedAt: delivery.completedAt,
    );
    
    await _db.deliveriesBox.put(orderId, updated);
    return updated;
  }

  // =========================================================================
  // DELETE Operations
  // =========================================================================

  /// Delete a delivery
  Future<void> deleteDelivery(String orderId) async {
    await _db.deliveriesBox.delete(orderId);
    print('🗑️ Deleted delivery: $orderId');
  }

  /// Delete all deliveries
  Future<void> deleteAllDeliveries() async {
    await _db.deliveriesBox.clear();
    print('🗑️ Deleted all deliveries');
  }

  // =========================================================================
  // FEE CALCULATIONS (delegated to centralized FeeCalculator)
  // =========================================================================

  /// Calculate order fee based on sequence
  /// Delegated to FeeCalculator for consistency
  int _calculateOrderFee(int orderSequence) {
    return FeeCalculator.calculateOrderFee(orderSequence);
  }

  /// Calculate distance fee
  /// Delegated to FeeCalculator for consistency
  int _calculateDistanceFee(double distanceKm) {
    return FeeCalculator.calculateDistanceFee(distanceKm);
  }

  // =========================================================================
  // INCOME Statistics
  // =========================================================================

  /// Get income breakdown for a date
  Future<IncomeBreakdown> getIncomeBreakdown(DateTime date) async {
    final deliveries = await getDeliveriesByDate(date);
    final completed = deliveries.where((d) => d.status == 'completed').toList();
    
    int totalOrderFee = 0;
    int totalDistanceFee = 0;
    int totalTip = 0;
    
    for (final d in completed) {
      totalOrderFee += d.orderFee;
      totalDistanceFee += d.distanceFee;
      totalTip += d.tip;
    }
    
    return IncomeBreakdown(
      orderCount: completed.length,
      totalOrderFee: totalOrderFee,
      totalDistanceFee: totalDistanceFee,
      totalTip: totalTip,
      totalIncome: totalOrderFee + totalDistanceFee + totalTip,
    );
  }

  /// Get income for a user on a date
  Future<IncomeBreakdown> getUserDailyIncome(String userId, DateTime date) async {
    final deliveries = await getDeliveriesByUserAndDate(userId, date);
    final completed = deliveries.where((d) => d.status == 'completed').toList();
    
    int totalOrderFee = 0;
    int totalDistanceFee = 0;
    int totalTip = 0;
    
    for (final d in completed) {
      totalOrderFee += d.orderFee;
      totalDistanceFee += d.distanceFee;
      totalTip += d.tip;
    }
    
    return IncomeBreakdown(
      orderCount: completed.length,
      totalOrderFee: totalOrderFee,
      totalDistanceFee: totalDistanceFee,
      totalTip: totalTip,
      totalIncome: totalOrderFee + totalDistanceFee + totalTip,
    );
  }

  /// Get monthly income summary
  Future<MonthlyIncomeSummary> getMonthlyIncomeSummary(int year, int month) async {
    final deliveries = await getDeliveriesByMonth(year, month);
    final completed = deliveries.where((d) => d.status == 'completed').toList();
    
    // Group by date to count working days
    final Map<String, List<DeliveryModel>> byDate = {};
    for (final d in completed) {
      final key = '${d.deliveryDate.year}-${d.deliveryDate.month}-${d.deliveryDate.day}';
      byDate.putIfAbsent(key, () => []).add(d);
    }
    
    int totalOrderFee = 0;
    int totalDistanceFee = 0;
    int totalTip = 0;
    
    for (final d in completed) {
      totalOrderFee += d.orderFee;
      totalDistanceFee += d.distanceFee;
      totalTip += d.tip;
    }
    
    return MonthlyIncomeSummary(
      year: year,
      month: month,
      workingDays: byDate.length,
      totalOrders: completed.length,
      totalOrderFee: totalOrderFee,
      totalDistanceFee: totalDistanceFee,
      totalTip: totalTip,
      totalIncome: totalOrderFee + totalDistanceFee + totalTip,
    );
  }

  /// Get user's monthly income
  Future<MonthlyIncomeSummary> getUserMonthlyIncome(
    String userId,
    int year,
    int month,
  ) async {
    final deliveries = await getDeliveriesByUserAndMonth(userId, year, month);
    final completed = deliveries.where((d) => d.status == 'completed').toList();
    
    final Map<String, List<DeliveryModel>> byDate = {};
    for (final d in completed) {
      final key = '${d.deliveryDate.year}-${d.deliveryDate.month}-${d.deliveryDate.day}';
      byDate.putIfAbsent(key, () => []).add(d);
    }
    
    int totalOrderFee = 0;
    int totalDistanceFee = 0;
    int totalTip = 0;
    
    for (final d in completed) {
      totalOrderFee += d.orderFee;
      totalDistanceFee += d.distanceFee;
      totalTip += d.tip;
    }
    
    return MonthlyIncomeSummary(
      year: year,
      month: month,
      workingDays: byDate.length,
      totalOrders: completed.length,
      totalOrderFee: totalOrderFee,
      totalDistanceFee: totalDistanceFee,
      totalTip: totalTip,
      totalIncome: totalOrderFee + totalDistanceFee + totalTip,
    );
  }

  /// Get dates that have deliveries (for calendar display)
  Future<Set<DateTime>> getWorkingDates(int year, int month) async {
    final deliveries = await getDeliveriesByMonth(year, month);
    
    return deliveries.map((d) {
      return DateTime(
        d.deliveryDate.year,
        d.deliveryDate.month,
        d.deliveryDate.day,
      );
    }).toSet();
  }

  // =========================================================================
  // Helper Methods
  // =========================================================================

  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
           date1.month == date2.month &&
           date1.day == date2.day;
  }

  int get deliveryCount => _db.deliveriesBox.length;
}

/// Income breakdown for a single day
class IncomeBreakdown {
  final int orderCount;
  final int totalOrderFee;
  final int totalDistanceFee;
  final int totalTip;
  final int totalIncome;

  IncomeBreakdown({
    required this.orderCount,
    required this.totalOrderFee,
    required this.totalDistanceFee,
    required this.totalTip,
    required this.totalIncome,
  });
}

/// Income summary for a month
class MonthlyIncomeSummary {
  final int year;
  final int month;
  final int workingDays;
  final int totalOrders;
  final int totalOrderFee;
  final int totalDistanceFee;
  final int totalTip;
  final int totalIncome;

  MonthlyIncomeSummary({
    required this.year,
    required this.month,
    required this.workingDays,
    required this.totalOrders,
    required this.totalOrderFee,
    required this.totalDistanceFee,
    required this.totalTip,
    required this.totalIncome,
  });
}
