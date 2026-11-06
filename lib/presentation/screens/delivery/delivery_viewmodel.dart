import '../../viewmodels/base_viewmodel.dart';
import '../../../data/local/database_service.dart';
import '../../../data/models/delivery_model.dart';
import '../../../data/models/order_model.dart';
import '../../../data/repositories/delivery_repository.dart';
import '../../../data/repositories/order_repository.dart';
import '../../../data/repositories/customer_repository.dart';
import '../../../core/utils/text_parser.dart';

// ParsedOrderData is defined in text_parser.dart

/// DeliveryViewModel - Manages state for Delivery Screen
class DeliveryViewModel extends BaseViewModel {
  // Repositories for data operations
  final OrderRepository _orderRepository = OrderRepository();
  final CustomerRepository _customerRepository = CustomerRepository();
  final DeliveryRepository _deliveryRepository = DeliveryRepository();
  
  DateTime _selectedDate = DateTime.now();
  
  /// List of orders for selected date
  List<OrderModel> _orders = [];
  
  /// Cache customer names by customerId
  Map<String, String> _customerNames = {};
  
  /// Parsed order from text (preview before saving)
  ParsedOrderData? _parsedOrder;
  
  /// Parse error message
  String? _parseError;
  
  DateTime get selectedDate => _selectedDate;
  List<OrderModel> get orders => _orders;
  ParsedOrderData? get parsedOrder => _parsedOrder;
  String? get parseError => _parseError;
  bool get hasOrders => _orders.isNotEmpty;
  int get orderCount => _orders.length;
  
  /// Get customer name by customerId (from cache)
  String getCustomerName(String customerId) {
    return _customerNames[customerId] ?? 'Khách hàng';
  }
  
  /// Initialize ViewModel - load orders for today
  Future<void> initialize() async {
    await loadOrders();
  }

  /// Change selected date and reload orders
  Future<void> selectDate(DateTime date) async {
    _selectedDate = date;
    await loadOrders();
  }

  /// Go to today
  Future<void> goToToday() async {
    await selectDate(DateTime.now());
  }

  /// Load orders for selected date
  Future<void> loadOrders() async {
    try {
      setLoading();
      
      _orders = await _orderRepository.getOrdersByDate(_selectedDate);
      
      // Load customer names for all orders
      await _loadCustomerNames();
      
      // Sort by ceremony time
      _orders.sort((a, b) => a.ceremonyMinutes.compareTo(b.ceremonyMinutes));
      
      setSuccess();
    } catch (e) {
      setError('Không thể tải đơn hàng: $e');
    }
  }
  
  /// Load customer names for current orders into cache
  Future<void> _loadCustomerNames() async {
    for (final order in _orders) {
      if (!_customerNames.containsKey(order.customerId)) {
        final customer = await _customerRepository.getCustomerById(order.customerId);
        if (customer != null) {
          _customerNames[order.customerId] = customer.name;
        }
      }
    }
  }

  /// Parse raw order text
  bool parseOrderText(String rawText) {
    _parseError = null;
    _parsedOrder = null;
    
    if (rawText.trim().isEmpty) {
      _parseError = 'Vui lòng nhập văn bản đơn hàng';
      notifyListeners();
      return false;
    }

    final result = OrderTextParser.parse(rawText);
    
    if (result.success && result.data != null) {
      _parsedOrder = result.data;
      notifyListeners();
      return true;
    } else {
      _parseError = result.errorMessage ?? 'Lỗi không xác định';
      notifyListeners();
      return false;
    }
  }

  /// Clear parsed order
  void clearParsedOrder() {
    _parsedOrder = null;
    _parseError = null;
    notifyListeners();
  }

  /// Save the parsed order using new FK pattern
  Future<bool> saveParsedOrder() async {
    if (_parsedOrder == null) {
      setError('Không có đơn hàng để lưu');
      return false;
    }

    try {
      setLoading();
      
      final parsed = _parsedOrder!;
      
      // Use createOrderFromText with new FK pattern
      await _orderRepository.createOrderFromText(
        customerName: parsed.customerName,
        customerPhone: parsed.phoneNumber,
        customerAddress: parsed.ceremonyAddress,
        ceremonyDate: parsed.ceremonyDate,
        ceremonyTime: parsed.ceremonyTime ?? '',
        ceremonyAddress: parsed.ceremonyAddress,
        totalPrice: parsed.totalPrice,
        discount: 0,
        deposit: parsed.deposit,
        items: parsed.toItemsList(),
        importantNote: parsed.notes ?? '',
      );
      
      // Save ceremony date before clearing
      final orderDate = parsed.ceremonyDate;
      
      // Clear parsed order
      _parsedOrder = null;
      
      // Reload orders for the date of the new order
      await selectDate(orderDate);
      
      setSuccess();
      return true;
    } catch (e) {
      setError('Không thể lưu đơn hàng: $e');
      return false;
    }
  }

  /// Save a manually created order
  Future<bool> saveOrder(OrderModel order) async {
    try {
      setLoading();
      
      await _orderRepository.saveOrder(order);
      
      // Reload orders if the order is for selected date
      if (_isSameDay(order.ceremonyDate, _selectedDate)) {
        await loadOrders();
      }
      
      setSuccess();
      return true;
    } catch (e) {
      setError('Không thể lưu đơn hàng: $e');
      return false;
    }
  }

  /// Update an existing order
  Future<bool> updateOrder(OrderModel order) async {
    try {
      setLoading();
      
      await _orderRepository.updateOrder(order);
      await loadOrders();
      
      setSuccess();
      return true;
    } catch (e) {
      setError('Không thể cập nhật đơn hàng: $e');
      return false;
    }
  }

  /// Mark order as delivered
  Future<bool> markDelivered(String orderId) async {
    try {
      setLoading();
      
      await _orderRepository.markAsDelivered(orderId);
      await loadOrders();
      
      setSuccess();
      return true;
    } catch (e) {
      setError('Không thể cập nhật trạng thái: $e');
      return false;
    }
  } 

  /// Bản ghi giao hàng của một đơn (null nếu chưa có)
  Future<DeliveryModel?> getDelivery(String orderId) {
    return _deliveryRepository.getDeliveryByOrderId(orderId);
  }

  /// Số thứ tự của đơn sắp hoàn thành trong ngày
  Future<int> nextOrderSequence(DateTime date) {
    return _deliveryRepository.getNextOrderSequence(date);
  }

  /// START: tạo bản ghi giao hàng cho các đơn đang chờ của ngày đang xem.
  Future<bool> startDeliveries() async {
    try {
      setLoading();

      final pending = _orders
          .where((o) => o.status == OrderModel.statusPending)
          .toList();

      for (final order in pending) {
        final existing = await _deliveryRepository.getDeliveryByOrderId(order.id!);
        if (existing == null) {
          await _deliveryRepository.createDelivery(
            orderId: order.id!,
            userId: DatabaseService.defaultUserId,
            deliveryDate: order.ceremonyDate,
            distanceKm: 0,
            snapshotCustomerName: _customerNameOf(order),
            snapshotTemplateName: order.snapshotTemplateName,
          );
        }
        await _deliveryRepository.startDelivery(order.id!);
        await _orderRepository.updateOrder(
          order.copyWith(status: OrderModel.statusConfirmed),
        );
      }

      await loadOrders();
      return true;
    } catch (e) {
      setError('Không thể bắt đầu giao hàng: $e');
      return false;
    }
  }

  /// Hoàn thành một đơn: lưu km, tip và tính thu nhập.
  Future<bool> completeDelivery({
    required OrderModel order,
    required double distanceKm,
    int tip = 0,
  }) async {
    try {
      setLoading();

      await _deliveryRepository.completeDeliveryWithDistance(
        orderId: order.id!,
        userId: DatabaseService.defaultUserId,
        deliveryDate: order.ceremonyDate,
        distanceKm: distanceKm,
        tip: tip,
        snapshotCustomerName: _customerNameOf(order),
        snapshotTemplateName: order.snapshotTemplateName,
      );

      await loadOrders();
      return true;
    } catch (e) {
      setError('Không thể hoàn thành đơn: $e');
      return false;
    }
  }

  String _customerNameOf(OrderModel order) {
    return order.snapshotCustomerName ?? getCustomerName(order.customerId);
  }

  /// Delete an order
  Future<bool> deleteOrder(String orderId) async {
    try {
      setLoading();
      
      await _orderRepository.deleteOrder(orderId);
      await loadOrders();
      
      setSuccess();
      return true;
    } catch (e) {
      setError('Không thể xóa đơn hàng: $e');
      return false;
    }
  }

  /// Check if two dates are the same day
  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
           date1.month == date2.month &&
           date1.day == date2.day;
  }

  /// Check if selected date is today
  bool get isToday => _isSameDay(_selectedDate, DateTime.now());

  /// Format selected date for display
  String get formattedDate {
    return '${_selectedDate.day.toString().padLeft(2, '0')}/'
           '${_selectedDate.month.toString().padLeft(2, '0')}/'
           '${_selectedDate.year}';
  }
}
