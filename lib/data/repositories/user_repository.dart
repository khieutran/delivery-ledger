// =============================================================================
// FILE: user_repository.dart
// PURPOSE: Handle all User data operations (CRUD)
// =============================================================================
//
// USER TABLE:
// - Stores staff/manager information
// - Links to Role via roleId (FK)
// - Used for delivery assignment and income tracking
// =============================================================================

import '../local/database_service.dart';
import '../models/user_model.dart';
import 'role_repository.dart';

/// UserRepository - Handles all user-related data operations
class UserRepository {
  final DatabaseService _db = DatabaseService.instance;
  final RoleRepository _roleRepo = RoleRepository();

  // =========================================================================
  // CREATE Operations
  // =========================================================================

  /// Save a new user to database
  Future<UserModel> saveUser(UserModel user) async {
    if (user.id.isEmpty) {
      user = UserModel(
        id: DatabaseService.generateId(),
        name: user.name,
        phoneNumber: user.phoneNumber,
        address: user.address,
        roleId: user.roleId,
        onboardingDay: user.onboardingDay,
        isActive: user.isActive,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    }
    
    await _db.usersBox.put(user.id, user);
    print('💾 Saved user: ${user.name}');
    return user;
  }

  /// Create a new user with name and role
  Future<UserModel> createUser({
    required String name,
    required String roleId,
    String phoneNumber = '',
    String address = '',
  }) async {
    final user = UserModel(
      id: DatabaseService.generateId(),
      name: name,
      phoneNumber: phoneNumber,
      address: address,
      roleId: roleId,
      onboardingDay: DateTime.now(),
      isActive: true,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    
    await _db.usersBox.put(user.id, user);
    print('💾 Created user: ${user.name}');
    return user;
  }

  /// Create a new staff member
  Future<UserModel> createStaff({
    required String name,
    required String phoneNumber,
    String? address,
    DateTime? onboardingDay,
  }) async {
    final staffRole = await _roleRepo.getStaffRole();
    if (staffRole == null) {
      throw Exception('Staff role not found. Please seed roles first.');
    }
    
    final user = UserModel(
      id: DatabaseService.generateId(),
      name: name,
      phoneNumber: phoneNumber,
      address: address,
      roleId: staffRole.id,
      onboardingDay: onboardingDay ?? DateTime.now(),
      isActive: true,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    
    return saveUser(user);
  }

  /// Create a new manager
  Future<UserModel> createManager({
    required String name,
    required String phoneNumber,
    String? address,
  }) async {
    final managerRole = await _roleRepo.getManagerRole();
    if (managerRole == null) {
      throw Exception('Manager role not found. Please seed roles first.');
    }
    
    final user = UserModel(
      id: DatabaseService.generateId(),
      name: name,
      phoneNumber: phoneNumber,
      address: address,
      roleId: managerRole.id,
      onboardingDay: DateTime.now(),
      isActive: true,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    
    return saveUser(user);
  }

  // =========================================================================
  // READ Operations
  // =========================================================================

  /// Get all users
  Future<List<UserModel>> getAllUsers() async {
    return _db.usersBox.values.toList();
  }

  /// Get only active users
  Future<List<UserModel>> getActiveUsers() async {
    return _db.usersBox.values.where((user) => user.isActive).toList();
  }

  /// Get user by ID
  Future<UserModel?> getUserById(String id) async {
    return _db.usersBox.get(id);
  }

  /// Get user by phone number
  Future<UserModel?> getUserByPhone(String phoneNumber) async {
    final users = _db.usersBox.values.toList();
    try {
      return users.firstWhere((user) => user.phoneNumber == phoneNumber);
    } catch (e) {
      return null;
    }
  }

  /// Get all users with a specific role
  Future<List<UserModel>> getUsersByRole(String roleId) async {
    return _db.usersBox.values
        .where((user) => user.roleId == roleId)
        .toList();
  }

  /// Get all staff members
  Future<List<UserModel>> getAllStaff() async {
    final staffRole = await _roleRepo.getStaffRole();
    if (staffRole == null) return [];
    return getUsersByRole(staffRole.id);
  }

  /// Get all managers
  Future<List<UserModel>> getAllManagers() async {
    final managerRole = await _roleRepo.getManagerRole();
    if (managerRole == null) return [];
    return getUsersByRole(managerRole.id);
  }

  /// Get user with their role info
  Future<Map<String, dynamic>?> getUserWithRole(String userId) async {
    final user = await getUserById(userId);
    if (user == null) return null;
    
    final role = await _roleRepo.getRoleById(user.roleId);
    
    return {
      'user': user,
      'role': role,
    };
  }

  // =========================================================================
  // UPDATE Operations
  // =========================================================================

  /// Update a user
  Future<UserModel> updateUser(UserModel user) async {
    final updatedUser = UserModel(
      id: user.id,
      name: user.name,
      phoneNumber: user.phoneNumber,
      address: user.address,
      roleId: user.roleId,
      onboardingDay: user.onboardingDay,
      isActive: user.isActive,
      createdAt: user.createdAt,
      updatedAt: DateTime.now(),
    );
    
    await _db.usersBox.put(updatedUser.id, updatedUser);
    print('📝 Updated user: ${updatedUser.name}');
    return updatedUser;
  }

  /// Deactivate a user (soft delete)
  Future<UserModel> deactivateUser(String id) async {
    final user = await getUserById(id);
    if (user == null) {
      throw Exception('User not found: $id');
    }
    
    final deactivatedUser = UserModel(
      id: user.id,
      name: user.name,
      phoneNumber: user.phoneNumber,
      address: user.address,
      roleId: user.roleId,
      onboardingDay: user.onboardingDay,
      isActive: false,
      createdAt: user.createdAt,
      updatedAt: DateTime.now(),
    );
    
    await _db.usersBox.put(deactivatedUser.id, deactivatedUser);
    print('🔒 Deactivated user: ${deactivatedUser.name}');
    return deactivatedUser;
  }

  /// Reactivate a user
  Future<UserModel> reactivateUser(String id) async {
    final user = await getUserById(id);
    if (user == null) {
      throw Exception('User not found: $id');
    }
    
    final reactivatedUser = UserModel(
      id: user.id,
      name: user.name,
      phoneNumber: user.phoneNumber,
      address: user.address,
      roleId: user.roleId,
      onboardingDay: user.onboardingDay,
      isActive: true,
      createdAt: user.createdAt,
      updatedAt: DateTime.now(),
    );
    
    await _db.usersBox.put(reactivatedUser.id, reactivatedUser);
    print('🔓 Reactivated user: ${reactivatedUser.name}');
    return reactivatedUser;
  }

  // =========================================================================
  // DELETE Operations
  // =========================================================================

  /// Delete a user permanently
  /// WARNING: Consider using deactivateUser() instead for soft delete
  Future<void> deleteUser(String id) async {
    await _db.usersBox.delete(id);
    print('🗑️ Deleted user: $id');
  }

  // =========================================================================
  // PERMISSION HELPERS
  // =========================================================================

  /// Check if user is a manager
  Future<bool> isUserManager(String userId) async {
    final user = await getUserById(userId);
    if (user == null) return false;
    
    final role = await _roleRepo.getRoleById(user.roleId);
    return role?.code == RoleRepository.roleManager;
  }

  /// Check if user is staff
  Future<bool> isUserStaff(String userId) async {
    final user = await getUserById(userId);
    if (user == null) return false;
    
    final role = await _roleRepo.getRoleById(user.roleId);
    return role?.code == RoleRepository.roleStaff;
  }
}
