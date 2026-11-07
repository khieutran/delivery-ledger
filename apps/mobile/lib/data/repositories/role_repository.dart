// =============================================================================
// FILE: role_repository.dart
// PURPOSE: Handle all Role data operations (CRUD)
// =============================================================================
//
// ROLE TABLE:
// - Stores user roles (Manager, Staff)
// - Used for permission control
// - Seeded with initial data on first app launch
// =============================================================================

import '../local/database_service.dart';
import '../models/role_model.dart';

/// RoleRepository - Handles all role-related data operations
class RoleRepository {
  final DatabaseService _db = DatabaseService.instance;

  // =========================================================================
  // CONSTANTS - Role codes
  // =========================================================================
  static const String roleManager = 'MANAGER';
  static const String roleStaff = 'STAFF';

  // =========================================================================
  // SEED DATA
  // =========================================================================

  /// Initialize default roles if not exist
  /// Call this on app startup
  Future<void> seedRoles() async {
    final existingRoles = await getAllRoles();
    
    if (existingRoles.isEmpty) {
      print('🌱 Seeding default roles...');
      
      // Create Manager role
      await saveRole(RoleModel(
        id: 'role_manager',
        code: roleManager,
        name: 'Quản lý',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ));
      
      // Create Staff role
      await saveRole(RoleModel(
        id: 'role_staff',
        code: roleStaff,
        name: 'Nhân viên',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ));
      
      print('✅ Seeded 2 default roles');
    }
  }

  // =========================================================================
  // CREATE Operations
  // =========================================================================

  /// Save a role to database
  Future<RoleModel> saveRole(RoleModel role) async {
    if (role.id.isEmpty) {
      role = RoleModel(
        id: DatabaseService.generateId(),
        code: role.code,
        name: role.name,
        createdAt: role.createdAt,
        updatedAt: DateTime.now(),
      );
    }
    
    await _db.rolesBox.put(role.id, role);
    print('💾 Saved role: ${role.code} - ${role.name}');
    return role;
  }

  // =========================================================================
  // READ Operations
  // =========================================================================

  /// Get all roles
  Future<List<RoleModel>> getAllRoles() async {
    return _db.rolesBox.values.toList();
  }

  /// Get role by ID
  Future<RoleModel?> getRoleById(String id) async {
    return _db.rolesBox.get(id);
  }

  /// Get role by code (MANAGER, STAFF)
  Future<RoleModel?> getRoleByCode(String code) async {
    final roles = _db.rolesBox.values.toList();
    try {
      return roles.firstWhere((role) => role.code == code);
    } catch (e) {
      return null;
    }
  }

  /// Get Manager role
  Future<RoleModel?> getManagerRole() async {
    return getRoleByCode(roleManager);
  }

  /// Get Staff role
  Future<RoleModel?> getStaffRole() async {
    return getRoleByCode(roleStaff);
  }

  // =========================================================================
  // UPDATE Operations
  // =========================================================================

  /// Update a role
  Future<RoleModel> updateRole(RoleModel role) async {
    final updatedRole = RoleModel(
      id: role.id,
      code: role.code,
      name: role.name,
      createdAt: role.createdAt,
      updatedAt: DateTime.now(),
    );
    
    await _db.rolesBox.put(updatedRole.id, updatedRole);
    print('📝 Updated role: ${updatedRole.code}');
    return updatedRole;
  }

  // =========================================================================
  // DELETE Operations
  // =========================================================================

  /// Delete a role
  /// WARNING: Should check if any users have this role first!
  Future<void> deleteRole(String id) async {
    await _db.rolesBox.delete(id);
    print('🗑️ Deleted role: $id');
  }

  // =========================================================================
  // PERMISSION HELPERS
  // =========================================================================

  /// Check if a role code is Manager
  bool isManager(String roleCode) {
    return roleCode == roleManager;
  }

  /// Check if a role code is Staff
  bool isStaff(String roleCode) {
    return roleCode == roleStaff;
  }
}
