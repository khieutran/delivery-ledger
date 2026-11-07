// =============================================================================
// FILE: role_model.dart
// PURPOSE: Define Role data structure (Staff, Manager, etc.)
// =============================================================================

import 'package:hive/hive.dart';

part 'role_model.g.dart';

/// RoleModel - Defines user roles in the system
/// 
/// Examples:
/// - code: "STAFF", name: "Nhân viên giao hàng"
/// - code: "MANAGER", name: "Quản lý"
@HiveType(typeId: 2)
class RoleModel extends HiveObject {
  
  /// Unique identifier
  @HiveField(0)
  String id;
  
  /// Role code (unique, uppercase)
  /// Examples: "STAFF", "MANAGER", "ADMIN"
  @HiveField(1)
  String code;
  
  /// Display name
  /// Examples: "Nhân viên giao hàng", "Quản lý"
  @HiveField(2)
  String name;
  
  /// When this role was created
  @HiveField(3)
  DateTime createdAt;
  
  /// When this role was last updated
  @HiveField(4)
  DateTime updatedAt;

  RoleModel({
    required this.id,
    required this.code,
    required this.name,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  /// Predefined role codes
  static const String codeStaff = 'STAFF';
  static const String codeManager = 'MANAGER';

  @override
  String toString() => 'RoleModel(id: $id, code: $code, name: $name)';
}
