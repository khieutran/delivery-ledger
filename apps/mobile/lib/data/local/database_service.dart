// =============================================================================
// FILE: database_service.dart
// PURPOSE: Initialize and manage Hive database
// =============================================================================
//
// UPDATED to support all tables from Class Diagram:
// - Role (typeId: 2)
// - User (typeId: 3)
// - Customer (typeId: 4)
// - CeremonyItem (typeId: 5)
// - CeremonyTemplate (typeId: 6)
// - CeremonyTemplateItem (typeId: 7)
// - OrderItem (typeId: 8)
// - Order (typeId: 0) - existing
// - Delivery (typeId: 1) - existing
// =============================================================================

import 'dart:typed_data';

import 'package:hive_flutter/hive_flutter.dart';

// Import all models
import '../models/order_model.dart';
import '../models/delivery_model.dart';
import '../models/role_model.dart';
import '../models/user_model.dart';
import '../models/customer_model.dart';
import '../models/ceremony_item_model.dart';
import '../models/ceremony_template_model.dart';
import '../models/ceremony_template_item_model.dart';
import '../models/order_item_model.dart';

/// DatabaseService - Manages Hive database operations
/// 
/// Singleton pattern - only one instance exists
class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  // =========================================================================
  // BOX NAMES (like table names in SQL)
  // =========================================================================
  static const String ordersBoxName = 'orders';
  static const String deliveriesBoxName = 'deliveries';
  static const String rolesBoxName = 'roles';
  static const String usersBoxName = 'users';
  static const String customersBoxName = 'customers';
  static const String ceremonyItemsBoxName = 'ceremony_items';
  static const String ceremonyTemplatesBoxName = 'ceremony_templates';
  static const String ceremonyTemplateItemsBoxName = 'ceremony_template_items';
  static const String orderItemsBoxName = 'order_items';
  static const String settingsBoxName = 'settings';

  /// Người dùng mặc định: app hiện chỉ có một nhân viên, chưa có đăng nhập.
  static const String defaultUserId = 'user_default';

  // =========================================================================
  // BOX INSTANCES (storage containers)
  // =========================================================================
  late Box<OrderModel> _ordersBox;
  late Box<DeliveryModel> _deliveriesBox;
  late Box<RoleModel> _rolesBox;
  late Box<UserModel> _usersBox;
  late Box<CustomerModel> _customersBox;
  late Box<CeremonyItemModel> _ceremonyItemsBox;
  late Box<CeremonyTemplateModel> _ceremonyTemplatesBox;
  late Box<CeremonyTemplateItemModel> _ceremonyTemplateItemsBox;
  late Box<OrderItemModel> _orderItemsBox;
  late Box<dynamic> _settingsBox;

  bool _isInitialized = false;

  // =========================================================================
  // GETTERS FOR BOXES
  // =========================================================================
  
  Box<OrderModel> get ordersBox {
    _checkInitialized();
    return _ordersBox;
  }

  Box<DeliveryModel> get deliveriesBox {
    _checkInitialized();
    return _deliveriesBox;
  }

  Box<RoleModel> get rolesBox {
    _checkInitialized();
    return _rolesBox;
  }

  Box<UserModel> get usersBox {
    _checkInitialized();
    return _usersBox;
  }

  Box<CustomerModel> get customersBox {
    _checkInitialized();
    return _customersBox;
  }

  Box<CeremonyItemModel> get ceremonyItemsBox {
    _checkInitialized();
    return _ceremonyItemsBox;
  }

  Box<CeremonyTemplateModel> get ceremonyTemplatesBox {
    _checkInitialized();
    return _ceremonyTemplatesBox;
  }

  Box<CeremonyTemplateItemModel> get ceremonyTemplateItemsBox {
    _checkInitialized();
    return _ceremonyTemplateItemsBox;
  }

  Box<OrderItemModel> get orderItemsBox {
    _checkInitialized();
    return _orderItemsBox;
  }

  Box<dynamic> get settingsBox {
    _checkInitialized();
    return _settingsBox;
  }

  void _checkInitialized() {
    if (!_isInitialized) {
      throw StateError(
        'DatabaseService chưa được khởi tạo! '
        'Hãy gọi DatabaseService.instance.initialize() trước.'
      );
    }
  }

  // =========================================================================
  // INITIALIZATION
  // =========================================================================

  /// Initialize the database - MUST be called in main.dart
  ///
  /// [storagePath] chỉ dùng trong test, để lưu Hive vào thư mục tạm.
  /// [inMemory] chỉ dùng trong test giao diện, vì ghi file thật không chạy được
  /// trong thời gian giả của `testWidgets`.
  Future<void> initialize({String? storagePath, bool inMemory = false}) async {
    if (_isInitialized) {
      print('DatabaseService đã được khởi tạo rồi.');
      return;
    }

    try {
      // Step 1: Initialize Hive
      if (storagePath != null) {
        Hive.init(storagePath);
      } else {
        await Hive.initFlutter();
      }
      
      // Step 2: Register all adapters
      _registerAdapters();
      
      // Step 3: Open all boxes
      await _openBoxes(inMemory ? Uint8List(0) : null);
      
      // Step 4: Seed default data if needed
      await _seedDefaultData();

      _isInitialized = true;
      print('✅ DatabaseService khởi tạo thành công!');
    } catch (e) {
      print('❌ Lỗi khởi tạo DatabaseService: $e');
      rethrow;
    }
  }

  /// Register Hive adapters for all models
  /// 
  /// TYPE IDs:
  /// 0 = OrderModel
  /// 1 = DeliveryModel
  /// 2 = RoleModel
  /// 3 = UserModel
  /// 4 = CustomerModel
  /// 5 = CeremonyItemModel
  /// 6 = CeremonyTemplateModel
  /// 7 = CeremonyTemplateItemModel
  /// 8 = OrderItemModel
  void _registerAdapters() {
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(OrderModelAdapter());
    }
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(DeliveryModelAdapter());
    }
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(RoleModelAdapter());
    }
    if (!Hive.isAdapterRegistered(3)) {
      Hive.registerAdapter(UserModelAdapter());
    }
    if (!Hive.isAdapterRegistered(4)) {
      Hive.registerAdapter(CustomerModelAdapter());
    }
    if (!Hive.isAdapterRegistered(5)) {
      Hive.registerAdapter(CeremonyItemModelAdapter());
    }
    if (!Hive.isAdapterRegistered(6)) {
      Hive.registerAdapter(CeremonyTemplateModelAdapter());
    }
    if (!Hive.isAdapterRegistered(7)) {
      Hive.registerAdapter(CeremonyTemplateItemModelAdapter());
    }
    if (!Hive.isAdapterRegistered(8)) {
      Hive.registerAdapter(OrderItemModelAdapter());
    }
  }

  /// Open all Hive boxes
  Future<void> _openBoxes(Uint8List? bytes) async {
    _ordersBox = await Hive.openBox<OrderModel>(ordersBoxName, bytes: bytes);
    _deliveriesBox = await Hive.openBox<DeliveryModel>(deliveriesBoxName, bytes: bytes);
    _rolesBox = await Hive.openBox<RoleModel>(rolesBoxName, bytes: bytes);
    _usersBox = await Hive.openBox<UserModel>(usersBoxName, bytes: bytes);
    _customersBox = await Hive.openBox<CustomerModel>(customersBoxName, bytes: bytes);
    _ceremonyItemsBox = await Hive.openBox<CeremonyItemModel>(ceremonyItemsBoxName, bytes: bytes);
    _ceremonyTemplatesBox = await Hive.openBox<CeremonyTemplateModel>(ceremonyTemplatesBoxName, bytes: bytes);
    _ceremonyTemplateItemsBox = await Hive.openBox<CeremonyTemplateItemModel>(ceremonyTemplateItemsBoxName, bytes: bytes);
    _orderItemsBox = await Hive.openBox<OrderItemModel>(orderItemsBoxName, bytes: bytes);
    _settingsBox = await Hive.openBox<dynamic>(settingsBoxName, bytes: bytes);
    
    print('📦 Opened ${_getBoxCount()} boxes');
  }

  String _getBoxCount() {
    return 'orders(${_ordersBox.length}), '
           'deliveries(${_deliveriesBox.length}), '
           'roles(${_rolesBox.length}), '
           'users(${_usersBox.length}), '
           'customers(${_customersBox.length}), '
           'ceremonyItems(${_ceremonyItemsBox.length}), '
           'ceremonyTemplates(${_ceremonyTemplatesBox.length})';
  }

  /// Seed default data (roles, etc.)
  Future<void> _seedDefaultData() async {
    // Seed default roles if empty
    if (_rolesBox.isEmpty) {
      await _rolesBox.put('role_staff', RoleModel(
        id: 'role_staff',
        code: RoleModel.codeStaff,
        name: 'Nhân viên giao hàng',
      ));
      await _rolesBox.put('role_manager', RoleModel(
        id: 'role_manager',
        code: RoleModel.codeManager,
        name: 'Quản lý',
      ));
      print('🌱 Seeded default roles');
    }

    // Seed default user if empty
    if (!_usersBox.containsKey(defaultUserId)) {
      await _usersBox.put(defaultUserId, UserModel(
        id: defaultUserId,
        name: 'Nhân viên giao hàng',
        phoneNumber: '',
        roleId: 'role_staff',
        onboardingDay: DateTime.now(),
      ));
    }
  }

  // =========================================================================
  // UTILITY METHODS
  // =========================================================================

  /// Close all boxes
  Future<void> close() async {
    await _ordersBox.close();
    await _deliveriesBox.close();
    await _rolesBox.close();
    await _usersBox.close();
    await _customersBox.close();
    await _ceremonyItemsBox.close();
    await _ceremonyTemplatesBox.close();
    await _ceremonyTemplateItemsBox.close();
    await _orderItemsBox.close();
    await _settingsBox.close();
    _isInitialized = false;
    print('🔒 DatabaseService đã đóng.');
  }

  /// Clear all data (for testing/reset)
  Future<void> clearAll() async {
    await _ordersBox.clear();
    await _deliveriesBox.clear();
    await _rolesBox.clear();
    await _usersBox.clear();
    await _customersBox.clear();
    await _ceremonyItemsBox.clear();
    await _ceremonyTemplatesBox.clear();
    await _ceremonyTemplateItemsBox.clear();
    await _orderItemsBox.clear();
    await _settingsBox.clear();
    print('🗑️ Đã xóa tất cả dữ liệu.');
  }

  /// Generate unique ID based on timestamp
  static String generateId() {
    return DateTime.now().millisecondsSinceEpoch.toString();
  }

  /// Generate unique ID with prefix
  static String generateIdWithPrefix(String prefix) {
    return '${prefix}_${DateTime.now().millisecondsSinceEpoch}';
  }
}
