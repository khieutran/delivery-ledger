// =============================================================================
// FILE: order_model.dart
// PURPOSE: Define the Order data structure
// =============================================================================
//
// UPDATED to match Class Diagram:
// - Added customerId (FK to Customer)
// - Added ceremonyTemplateId (FK to CeremonyTemplate)
// - Added snapshotTemplateName (snapshot pattern)
// - Renamed some fields to match diagram
// - Added discount field
// =============================================================================

import 'package:hive/hive.dart';

part 'order_model.g.dart';

/// OrderModel - Represents a single order from customer
/// 
/// Relationships:
/// - customerId → Customer (N:1)
/// - ceremonyTemplateId → CeremonyTemplate (N:1)
/// - OrderItem → Order (1:N)
/// - Delivery → Order (1:1)
@HiveType(typeId: 0)
class OrderModel extends HiveObject {
  
  /// Unique identifier for this order
  @HiveField(0)
  String? id;
  
  /// Foreign key to Customer table
  @HiveField(1)
  String customerId;
  
  /// Foreign key to CeremonyTemplate table (optional)
  /// Null if order is custom (not from template)
  @HiveField(2)
  String? ceremonyTemplateId;
  
  /// Snapshot: Template name at time of order
  /// Preserved even if template is renamed later
  @HiveField(3)
  String snapshotTemplateName;
  
  /// Date when ceremony will happen
  @HiveField(4)
  DateTime ceremonyDate;
  
  /// Time for ceremony
  /// Example: "9H30 CÓ MẶT"
  @HiveField(5)
  String ceremonyTime;
  
  /// Delivery address for this order
  /// May differ from customer's default address
  @HiveField(6)
  String ceremonyAddress;
  
  /// Important notes (special requests, instructions)
  @HiveField(7)
  String importantNote;
  
  /// Total price in VND
  @HiveField(8)
  int totalPrice;
  
  /// Discount amount in VND
  @HiveField(9)
  int discount;
  
  /// Deposit already paid in VND
  @HiveField(10)
  int deposit;
  
  /// Remaining = totalPrice - discount - deposit
  @HiveField(11)
  int remaining;
  
  /// Order status: pending, confirmed, delivered, cancelled
  @HiveField(12)
  String status;
  
  /// When order was created
  @HiveField(13)
  DateTime createdAt;
  
  /// When order was last updated
  @HiveField(14)
  DateTime updatedAt;
  
  // =========================================================================
  // SNAPSHOT FIELDS (for historical accuracy)
  // =========================================================================
  
  /// Snapshot: Customer name at order time
  @HiveField(15)
  String? snapshotCustomerName;
  
  /// Snapshot: Customer phone at order time
  @HiveField(16)
  String? snapshotPhoneNumber;
  
  /// Original raw text for reference
  @HiveField(17)
  String? rawText;

  /// Constructor
  OrderModel({
    this.id,
    required this.customerId,
    this.ceremonyTemplateId,
    required this.snapshotTemplateName,
    required this.ceremonyDate,
    required this.ceremonyTime,
    required this.ceremonyAddress,
    this.importantNote = '',
    required this.totalPrice,
    this.discount = 0,
    this.deposit = 0,
    int? remaining,
    this.status = 'pending',
    DateTime? createdAt,
    DateTime? updatedAt,
    // Snapshot fields
    this.snapshotCustomerName,
    this.snapshotPhoneNumber,
    this.rawText,
  }) : 
    remaining = remaining ?? (totalPrice - discount - deposit),
    createdAt = createdAt ?? DateTime.now(),
    updatedAt = updatedAt ?? DateTime.now();

  /// Calculate remaining amount
  int calculateRemaining() => totalPrice - discount - deposit;

  /// Update remaining when payment changes
  void updatePayment({int? newDeposit, int? newDiscount}) {
    if (newDeposit != null) deposit = newDeposit;
    if (newDiscount != null) discount = newDiscount;
    remaining = calculateRemaining();
    updatedAt = DateTime.now();
  }

  /// Giờ cúng quy ra số phút trong ngày, dùng để sắp xếp đơn.
  /// Đơn không có giờ hoặc giờ không đọc được xếp cuối danh sách.
  int get ceremonyMinutes {
    final match = RegExp(r'(\d{1,2})(?:\s*[:hH.]\s*(\d{1,2}))?\s*([aApP])?')
        .firstMatch(ceremonyTime);
    if (match == null) return 24 * 60;

    var hour = int.parse(match.group(1)!);
    final minute = int.tryParse(match.group(2) ?? '') ?? 0;
    final period = match.group(3)?.toLowerCase();
    if (period == 'p' && hour < 12) hour += 12;
    if (period == 'a' && hour == 12) hour = 0;
    return hour * 60 + minute;
  }

  /// Order status constants
  static const String statusPending = 'pending';
  static const String statusConfirmed = 'confirmed';
  static const String statusDelivered = 'delivered';
  static const String statusCancelled = 'cancelled';

  /// Create a copy with updated fields
  OrderModel copyWith({
    String? id,
    String? customerId,
    String? ceremonyTemplateId,
    String? snapshotTemplateName,
    DateTime? ceremonyDate,
    String? ceremonyTime,
    String? ceremonyAddress,
    String? importantNote,
    int? totalPrice,
    int? discount,
    int? deposit,
    int? remaining,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? snapshotCustomerName,
    String? snapshotPhoneNumber,
    String? rawText,
  }) {
    return OrderModel(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      ceremonyTemplateId: ceremonyTemplateId ?? this.ceremonyTemplateId,
      snapshotTemplateName: snapshotTemplateName ?? this.snapshotTemplateName,
      ceremonyDate: ceremonyDate ?? this.ceremonyDate,
      ceremonyTime: ceremonyTime ?? this.ceremonyTime,
      ceremonyAddress: ceremonyAddress ?? this.ceremonyAddress,
      importantNote: importantNote ?? this.importantNote,
      totalPrice: totalPrice ?? this.totalPrice,
      discount: discount ?? this.discount,
      deposit: deposit ?? this.deposit,
      remaining: remaining ?? this.remaining,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: DateTime.now(),
      snapshotCustomerName: snapshotCustomerName ?? this.snapshotCustomerName,
      snapshotPhoneNumber: snapshotPhoneNumber ?? this.snapshotPhoneNumber,
      rawText: rawText ?? this.rawText,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'customerId': customerId,
      'ceremonyTemplateId': ceremonyTemplateId,
      'snapshotTemplateName': snapshotTemplateName,
      'ceremonyDate': ceremonyDate.toIso8601String(),
      'ceremonyTime': ceremonyTime,
      'ceremonyAddress': ceremonyAddress,
      'importantNote': importantNote,
      'totalPrice': totalPrice,
      'discount': discount,
      'deposit': deposit,
      'remaining': remaining,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  @override
  String toString() {
    return 'OrderModel(id: $id, customer: $customerId, template: $snapshotTemplateName, total: $totalPrice)';
  }
}
