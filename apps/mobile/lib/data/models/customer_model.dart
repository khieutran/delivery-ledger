// =============================================================================
// FILE: customer_model.dart
// PURPOSE: Define Customer data structure
// =============================================================================

import 'package:hive/hive.dart';

part 'customer_model.g.dart';

/// CustomerModel - Represents a customer who places orders
/// 
/// Separating Customer from Order allows:
/// - Reusing customer info for repeat orders
/// - Customer history tracking
/// - Better data organization
@HiveType(typeId: 4)
class CustomerModel extends HiveObject {
  
  /// Unique identifier
  @HiveField(0)
  String id;
  
  /// Customer's name
  /// Example: "Chị Su", "Anh Nam"
  @HiveField(1)
  String name;
  
  /// Phone number(s)
  /// Can have multiple separated by space
  @HiveField(2)
  String phoneNumber;
  
  /// Default address (can be overridden per order)
  @HiveField(3)
  String? address;
  
  /// When this customer was created
  @HiveField(4)
  DateTime createdAt;
  
  /// When this customer was last updated
  @HiveField(5)
  DateTime updatedAt;

  CustomerModel({
    required this.id,
    required this.name,
    required this.phoneNumber,
    this.address,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  @override
  String toString() => 'CustomerModel(id: $id, name: $name, phone: $phoneNumber)';
}
