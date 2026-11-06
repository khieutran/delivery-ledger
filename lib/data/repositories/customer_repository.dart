// =============================================================================
// FILE: customer_repository.dart
// PURPOSE: Handle all Customer data operations (CRUD)
// =============================================================================
//
// CUSTOMER TABLE:
// - Stores customer information
// - Linked to Order via customerId
// - Reusable across multiple orders (returning customers)
// =============================================================================

import '../local/database_service.dart';
import '../models/customer_model.dart';

/// CustomerRepository - Handles all customer-related data operations
class CustomerRepository {
  final DatabaseService _db = DatabaseService.instance;

  // =========================================================================
  // CREATE Operations
  // =========================================================================

  /// Save a new customer to database
  Future<CustomerModel> saveCustomer(CustomerModel customer) async {
    if (customer.id.isEmpty) {
      customer = CustomerModel(
        id: DatabaseService.generateId(),
        name: customer.name,
        phoneNumber: customer.phoneNumber,
        address: customer.address,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    }
    
    await _db.customersBox.put(customer.id, customer);
    print('💾 Saved customer: ${customer.name}');
    return customer;
  }

  /// Create a new customer with basic info
  Future<CustomerModel> createCustomer({
    required String name,
    required String phoneNumber,
    String? address,
  }) async {
    final customer = CustomerModel(
      id: DatabaseService.generateId(),
      name: name,
      phoneNumber: phoneNumber,
      address: address,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    
    return saveCustomer(customer);
  }

  /// Find existing customer or create new one
  /// Useful when creating orders - avoid duplicate customers
  Future<CustomerModel> findOrCreateCustomer({
    required String name,
    required String phoneNumber,
    String? address,
  }) async {
    // Try to find by phone number first
    final existing = await getCustomerByPhone(phoneNumber);
    
    if (existing != null) {
      print('📱 Found existing customer: ${existing.name}');
      
      // Update address if provided and different
      if (address != null && address != existing.address) {
        return updateCustomer(CustomerModel(
          id: existing.id,
          name: name,
          phoneNumber: phoneNumber,
          address: address,
          createdAt: existing.createdAt,
          updatedAt: DateTime.now(),
        ));
      }
      
      return existing;
    }
    
    // Create new customer
    print('🆕 Creating new customer: $name');
    return createCustomer(
      name: name,
      phoneNumber: phoneNumber,
      address: address,
    );
  }

  // =========================================================================
  // READ Operations
  // =========================================================================

  /// Get all customers
  Future<List<CustomerModel>> getAllCustomers() async {
    return _db.customersBox.values.toList();
  }

  /// Get customer by ID
  Future<CustomerModel?> getCustomerById(String id) async {
    return _db.customersBox.get(id);
  }

  /// Get customer by phone number
  Future<CustomerModel?> getCustomerByPhone(String phoneNumber) async {
    final customers = _db.customersBox.values.toList();
    try {
      return customers.firstWhere(
        (customer) => customer.phoneNumber == phoneNumber,
      );
    } catch (e) {
      return null;
    }
  }

  /// Search customers by name (partial match)
  Future<List<CustomerModel>> searchCustomersByName(String query) async {
    final lowerQuery = query.toLowerCase();
    return _db.customersBox.values
        .where((customer) => customer.name.toLowerCase().contains(lowerQuery))
        .toList();
  }

  /// Search customers by phone (partial match)
  Future<List<CustomerModel>> searchCustomersByPhone(String query) async {
    return _db.customersBox.values
        .where((customer) => customer.phoneNumber.contains(query))
        .toList();
  }

  /// Search customers (by name or phone)
  Future<List<CustomerModel>> searchCustomers(String query) async {
    final lowerQuery = query.toLowerCase();
    return _db.customersBox.values
        .where((customer) =>
            customer.name.toLowerCase().contains(lowerQuery) ||
            customer.phoneNumber.contains(query))
        .toList();
  }

  /// Get customers sorted by name
  Future<List<CustomerModel>> getCustomersSortedByName() async {
    final customers = _db.customersBox.values.toList();
    customers.sort((a, b) => a.name.compareTo(b.name));
    return customers;
  }

  /// Get recently added customers
  Future<List<CustomerModel>> getRecentCustomers({int limit = 10}) async {
    final customers = _db.customersBox.values.toList();
    customers.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return customers.take(limit).toList();
  }

  // =========================================================================
  // UPDATE Operations
  // =========================================================================

  /// Update a customer
  Future<CustomerModel> updateCustomer(CustomerModel customer) async {
    final updatedCustomer = CustomerModel(
      id: customer.id,
      name: customer.name,
      phoneNumber: customer.phoneNumber,
      address: customer.address,
      createdAt: customer.createdAt,
      updatedAt: DateTime.now(),
    );
    
    await _db.customersBox.put(updatedCustomer.id, updatedCustomer);
    print('📝 Updated customer: ${updatedCustomer.name}');
    return updatedCustomer;
  }

  // =========================================================================
  // DELETE Operations
  // =========================================================================

  /// Delete a customer
  /// WARNING: Should check if customer has any orders first!
  Future<void> deleteCustomer(String id) async {
    await _db.customersBox.delete(id);
    print('🗑️ Deleted customer: $id');
  }

  /// Safe delete - only if no orders exist
  /// Returns true if deleted, false if has orders
  Future<bool> safeDeleteCustomer(String id, {
    required Future<int> Function(String customerId) countOrdersByCustomer,
  }) async {
    final orderCount = await countOrdersByCustomer(id);
    
    if (orderCount > 0) {
      print('⚠️ Cannot delete customer with $orderCount orders');
      return false;
    }
    
    await deleteCustomer(id);
    return true;
  }

  // =========================================================================
  // STATISTICS
  // =========================================================================

  /// Get total number of customers
  Future<int> getCustomerCount() async {
    return _db.customersBox.length;
  }
}
