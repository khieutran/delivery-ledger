// =============================================================================
// FILE: user_model.dart
// PURPOSE: Define User data structure (delivery staff, managers)
// =============================================================================

import 'package:hive/hive.dart';

part 'user_model.g.dart';

/// UserModel - Represents a user (employee) in the system
/// 
/// Users can be:
/// - Delivery staff (nhân viên giao hàng)
/// - Manager (quản lý)
@HiveType(typeId: 3)
class UserModel extends HiveObject {
  
  /// Unique identifier
  @HiveField(0)
  String id;
  
  /// User's full name
  @HiveField(1)
  String name;
  
  /// Phone number
  @HiveField(2)
  String phoneNumber;
  
  /// Address (optional)
  @HiveField(3)
  String? address;
  
  /// Foreign key to Role
  @HiveField(4)
  String roleId;
  
  /// Date when user joined
  @HiveField(5)
  DateTime onboardingDay;
  
  /// Is this user still active?
  @HiveField(6)
  bool isActive;
  
  /// When this user was created
  @HiveField(7)
  DateTime createdAt;
  
  /// When this user was last updated
  @HiveField(8)
  DateTime updatedAt;

  UserModel({
    required this.id,
    required this.name,
    required this.phoneNumber,
    this.address,
    required this.roleId,
    required this.onboardingDay,
    this.isActive = true,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  @override
  String toString() => 'UserModel(id: $id, name: $name, roleId: $roleId)';
}
