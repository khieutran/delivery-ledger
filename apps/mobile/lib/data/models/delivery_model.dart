// =============================================================================
// FILE: delivery_model.dart
// PURPOSE: Define Delivery data structure with income calculation
// =============================================================================
//
// UPDATED to match Class Diagram:
// - orderId is now PK and FK (1:1 with Order)
// - Added userId (FK to User - who delivered)
// - Added typeDelivery field
// - Added status field
// - Added startedAt, completedAt timestamps
// =============================================================================

import 'package:hive/hive.dart';
import '../../core/utils/fee_calculator.dart';

part 'delivery_model.g.dart';

/// DeliveryModel - Represents a completed delivery with income details
/// 
/// Relationships:
/// - orderId → Order (1:1, orderId is both PK and FK)
/// - userId → User (N:1, which staff delivered)
@HiveType(typeId: 1)
class DeliveryModel extends HiveObject {
  
  /// Primary Key AND Foreign Key to Order
  /// One Order can have only one Delivery
  @HiveField(0)
  String orderId;
  
  /// Foreign key to User (delivery staff)
  @HiveField(1)
  String userId;
  
  /// Date of delivery (just date, no time)
  @HiveField(2)
  DateTime deliveryDate;
  
  /// Order sequence number for the day (1 = first, 2 = second, etc.)
  @HiveField(3)
  int orderSequence;
  
  /// Distance in kilometers
  @HiveField(4)
  double distanceKm;
  
  /// Type of delivery
  /// Examples: "normal", "express", "self_pickup"
  @HiveField(5)
  String typeDelivery;
  
  /// Base order fee (120,000 for first, 100,000 for others)
  @HiveField(6)
  int orderFee;
  
  /// Distance fee: (distanceKm - 15) * 5000 if > 15km
  @HiveField(7)
  int distanceFee;
  
  /// Tip from customer
  @HiveField(8)
  int tip;
  
  /// Total income = orderFee + distanceFee + tip
  @HiveField(9)
  int totalIncome;
  
  /// Delivery status
  /// Examples: "assigned", "in_progress", "completed", "failed"
  @HiveField(10)
  String status;
  
  /// When delivery started
  @HiveField(11)
  DateTime? startedAt;
  
  /// When delivery completed
  @HiveField(12)
  DateTime? completedAt;
  
  // =========================================================================
  // SNAPSHOT FIELDS (for reporting without joins)
  // =========================================================================
  
  /// Snapshot: Customer name for easy display
  @HiveField(13)
  String? snapshotCustomerName;
  
  /// Snapshot: Package/template name for easy display
  @HiveField(14)
  String? snapshotTemplateName;

  /// Constructor
  DeliveryModel({
    required this.orderId,
    required this.userId,
    required this.deliveryDate,
    required this.orderSequence,
    required this.distanceKm,
    this.typeDelivery = 'normal',
    int? orderFee,
    int? distanceFee,
    this.tip = 0,
    int? totalIncome,
    this.status = 'assigned',
    this.startedAt,
    this.completedAt,
    this.snapshotCustomerName,
    this.snapshotTemplateName,
  }) : 
    // Calculate order fee using centralized FeeCalculator
    orderFee = orderFee ?? FeeCalculator.calculateOrderFee(orderSequence),
    // Calculate distance fee using centralized FeeCalculator
    distanceFee = distanceFee ?? FeeCalculator.calculateDistanceFee(distanceKm),
    // Calculate total income
    totalIncome = totalIncome ?? 0 {
    // Recalculate total after all fees are set
    this.totalIncome = this.orderFee + this.distanceFee + tip;
  }

  /// Delivery status constants
  static const String statusAssigned = 'assigned';
  static const String statusInProgress = 'in_progress';
  static const String statusCompleted = 'completed';
  static const String statusFailed = 'failed';

  /// Delivery type constants
  static const String typeNormal = 'normal';
  static const String typeExpress = 'express';
  static const String typeSelfPickup = 'self_pickup';

  /// Check if this is the first order of the day
  bool get isFirstOrder => orderSequence == 1;

  /// Check if distance fee applies
  bool get hasDistanceFee => distanceKm > 15;

  /// Start the delivery
  void startDelivery() {
    status = statusInProgress;
    startedAt = DateTime.now();
  }

  /// Complete the delivery
  void completeDelivery() {
    status = statusCompleted;
    completedAt = DateTime.now();
  }

  /// Mark as failed
  void failDelivery() {
    status = statusFailed;
    completedAt = DateTime.now();
  }

  /// Format total income as Vietnamese currency
  String get formattedTotalIncome {
    return '${_formatNumber(totalIncome)} VND';
  }

  String _formatNumber(int number) {
    return number.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'orderId': orderId,
      'userId': userId,
      'deliveryDate': deliveryDate.toIso8601String(),
      'orderSequence': orderSequence,
      'distanceKm': distanceKm,
      'typeDelivery': typeDelivery,
      'orderFee': orderFee,
      'distanceFee': distanceFee,
      'tip': tip,
      'totalIncome': totalIncome,
      'status': status,
      'startedAt': startedAt?.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'snapshotCustomerName': snapshotCustomerName,
      'snapshotTemplateName': snapshotTemplateName,
    };
  }

  @override
  String toString() {
    return 'DeliveryModel(order: $orderId, user: $userId, status: $status, total: $totalIncome)';
  }
}

// =============================================================================
// INCOME CALCULATION HELPER CLASS (delegates to FeeCalculator)
// =============================================================================

/// IncomeCalculator - Static methods for calculating delivery income
/// DEPRECATED: Use FeeCalculator instead. This class delegates to FeeCalculator
/// for backward compatibility.
class IncomeCalculator {
  IncomeCalculator._();

  /// Fee for first order of the day
  static const int firstOrderFee = FeeCalculator.firstOrderFee;
  
  /// Fee for subsequent orders
  static const int nextOrderFee = FeeCalculator.subsequentOrderFee;
  
  /// Minimum distance before distance fee applies
  static const double freeDistanceKm = FeeCalculator.freeDistanceKm;
  
  /// Fee per kilometer after free distance
  static const int feePerKm = FeeCalculator.feePerKm;

  /// Calculate order fee based on sequence
  static int calculateOrderFee(int orderSequence) {
    return FeeCalculator.calculateOrderFee(orderSequence);
  }

  /// Calculate distance fee
  static int calculateDistanceFee(double distanceKm) {
    return FeeCalculator.calculateDistanceFee(distanceKm);
  }

  /// Calculate total income for a single delivery
  static int calculateTotalIncome({
    required int orderSequence,
    required double distanceKm,
    int tip = 0,
  }) {
    return FeeCalculator.calculateTotalIncome(
      orderSequence: orderSequence,
      distanceKm: distanceKm,
      tip: tip,
    );
  }

  /// Calculate daily total income
  static int calculateDailyTotal(List<DeliveryModel> deliveries) {
    return deliveries.fold(0, (sum, d) => sum + d.totalIncome);
  }

  /// Calculate monthly total income
  static int calculateMonthlyTotal(List<DeliveryModel> deliveries) {
    return deliveries.fold(0, (sum, d) => sum + d.totalIncome);
  }

  /// Format number as Vietnamese currency
  static String formatCurrency(int amount) {
    return FeeCalculator.formatCurrencyVND(amount);
  }
}
