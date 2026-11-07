import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';
import '../../../core/constants/colors.dart';
import '../../../data/models/order_model.dart';
import '../../../features/connection/presentation/screens/connection_check_screen.dart';
import 'delivery_viewmodel.dart';
import 'widgets/add_order_dialog.dart';
import 'widgets/edit_order_dialog.dart';
import 'detail_delivery_screen.dart';

/// DeliveryScreenV2 - Main delivery screen matching reference design
class DeliveryScreenV2 extends StatefulWidget {
  const DeliveryScreenV2({super.key, this.healthCheck});

  /// Dùng để thay kiểm tra kết nối thật khi test.
  final HealthCheck? healthCheck;

  @override
  State<DeliveryScreenV2> createState() => _DeliveryScreenV2State();
}

class _DeliveryScreenV2State extends State<DeliveryScreenV2> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DeliveryViewModel>().initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE8F4F8), // Light blue background
      body: Consumer<DeliveryViewModel>(
        builder: (context, viewModel, child) {
          final stats = _calculateStats(viewModel);
          
          return Column(
            children: [
              // Header
              _buildHeader(viewModel, stats),
              
              // Stats bar
              _buildStatsBar(viewModel, stats),
              
              // Add order button
              _buildAddButton(),
              
              // Orders list
              Expanded(
                child: viewModel.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : viewModel.hasOrders
                        ? _buildOrdersList(viewModel)
                        : _buildEmptyState(),
              ),
              
              // START/END buttons
              if (viewModel.hasOrders) _buildActionButtons(viewModel, stats),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(DeliveryViewModel viewModel, _OrderStats stats) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 48, 16, 12),
      color: const Color(0xFFE8F4F8),
      child: Column(
        children: [
          // App title
          Row(
            children: [
              IconButton(
                tooltip: 'Hồ sơ',
                icon: const Icon(Icons.person_outline),
                onPressed: _showProfile,
              ),
              const Expanded(
                child: Text(
                  'SỔ GIAO HÀNG',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Kiểm tra kết nối',
                icon: const Icon(Icons.cloud_outlined),
                onPressed: _showConnectionCheck,
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Stats and date row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Giao Thành Công: ${stats.completed} - Đang Giao: ${stats.inProgress}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.black,
                ),
              ),
              Text(
                _formatDate(viewModel.selectedDate),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.black,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatsBar(DeliveryViewModel viewModel, _OrderStats stats) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Text(
            'Danh sách đơn hàng:',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.black,
            ),
          ),
          const Spacer(),
          ElevatedButton(
            onPressed: _showAddOrderDialog,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7BA7BC),
              foregroundColor: AppColors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              elevation: 0,
            ),
            child: const Text(
              'THÊM ĐƠN MỚI',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddButton() {
    return const SizedBox.shrink(); // Moved to stats bar
  }

  Widget _buildOrdersList(DeliveryViewModel viewModel) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: viewModel.orders.length,
      itemBuilder: (context, index) {
        final order = viewModel.orders[index];
        final customerName = viewModel.getCustomerName(order.customerId);
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _OrderCard(
            order: order,
            customerName: customerName,
            onTap: () => _showOrderDetails(order, customerName),
            onLongPress: () => showEditOrderDialog(context, order),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 64,
            color: AppColors.grey.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          const Text(
            'Chưa có đơn hàng',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.darkGrey,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Thêm đơn mới để bắt đầu giao hàng',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(DeliveryViewModel viewModel, _OrderStats stats) {
    final hasActiveDelivery = stats.inProgress > 0;
    
    return Container(
      padding: const EdgeInsets.all(16),
      color: const Color(0xFFE8F4F8),
      child: SafeArea(
        child: Row(
          children: [
            // START button
            if (!hasActiveDelivery && stats.pending > 0)
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _startDelivery(viewModel),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF90D5A8), // Light green
                    foregroundColor: AppColors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'START',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            
            if (hasActiveDelivery && stats.pending > 0) const SizedBox(width: 12),
            
            // END button
            if (hasActiveDelivery)
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _endDelivery(viewModel),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD4756B), // Light red
                    foregroundColor: AppColors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'END',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddOrderDialog() async {
    final added = await showAddOrderDialog(context);
    if (added && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đơn hàng đã được lưu!'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  void _showProfile() {
    final session = context.read<SessionController>();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProfileScreen(controller: session)),
    );
  }

  void _showConnectionCheck() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ConnectionCheckScreen(check: widget.healthCheck),
      ),
    );
  }

  void _showOrderDetails(OrderModel order, String customerName) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DetailDeliveryScreen(
          order: order,
          customerName: customerName,
        ),
      ),
    );
  }

  Future<void> _startDelivery(DeliveryViewModel viewModel) async {
    final pendingCount = viewModel.orders
        .where((o) => o.status == OrderModel.statusPending)
        .length;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bắt đầu giao hàng?'),
        content: Text('Bạn có $pendingCount đơn chờ giao.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Bắt đầu'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await viewModel.startDeliveries();
    }
  }

  /// END không tự hoàn thành đơn: mỗi đơn cần km và tip để tính đúng thu nhập.
  Future<void> _endDelivery(DeliveryViewModel viewModel) async {
    final inProgressCount = viewModel.orders
        .where((o) => o.status == OrderModel.statusConfirmed)
        .length;

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Chưa thể kết thúc'),
        content: Text(
          'Còn $inProgressCount đơn đang giao. '
          'Hãy mở từng đơn, nhập km và tip rồi bấm HOÀN THÀNH ĐƠN.',
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đã hiểu'),
          ),
        ],
      ),
    );
  }

  _OrderStats _calculateStats(DeliveryViewModel viewModel) {
    int completed = 0;
    int inProgress = 0;
    int pending = 0;

    for (final order in viewModel.orders) {
      final status = order.status.toLowerCase();
      if (status == OrderModel.statusCancelled) continue;
      if (status.contains('delivered') || status.contains('completed')) {
        completed++;
      } else if (status.contains('confirmed') || status.contains('progress')) {
        inProgress++;
      } else {
        pending++;
      }
    }

    return _OrderStats(
      completed: completed,
      inProgress: inProgress,
      pending: pending,
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
}

class _OrderStats {
  final int completed;
  final int inProgress;
  final int pending;

  _OrderStats({
    required this.completed,
    required this.inProgress,
    required this.pending,
  });
}

/// Order card matching reference design
class _OrderCard extends StatelessWidget {
  final OrderModel order;
  final String customerName;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _OrderCard({
    required this.order,
    required this.customerName,
    required this.onTap,
    required this.onLongPress,
  });

  bool get _isCancelled => order.status == OrderModel.statusCancelled;

  Color get _cardColor {
    if (_isCancelled) return const Color(0xFFB0BEC5); // Grey - cancelled
    final status = order.status.toLowerCase();
    if (status.contains('delivered') || status.contains('completed')) {
      return const Color(0xFF1565C0); // Dark blue - completed
    } else if (status.contains('confirmed') || status.contains('progress')) {
      return const Color(0xFF42A5F5); // Medium blue - in progress
    } else {
      return const Color(0xFF90CAF9); // Light blue - pending
    }
  }

  String get _statusText {
    if (_isCancelled) return 'Đã Hủy';
    final status = order.status.toLowerCase();
    if (status.contains('delivered') || status.contains('completed')) {
      return 'Đã Giao';
    } else if (status.contains('confirmed') || status.contains('progress')) {
      return 'Đang Giao';
    } else {
      return 'Chờ Giao';
    }
  }

  Color get _statusColor {
    if (_isCancelled) return const Color(0xFF78909C); // Blue grey
    final status = order.status.toLowerCase();
    if (status.contains('delivered') || status.contains('completed')) {
      return const Color(0xFF4CAF50); // Green
    } else if (status.contains('confirmed') || status.contains('progress')) {
      return const Color(0xFFFF9800); // Orange
    } else {
      return const Color(0xFFFFC107); // Yellow
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Customer and Package row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left: Customer
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Khách hàng:',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        customerName.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 18,
                          color: AppColors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                // Divider
                Container(
                  width: 1,
                  height: 40,
                  color: AppColors.white.withOpacity(0.5),
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                ),
                // Right: Package
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Gói Cúng:',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        order.snapshotTemplateName.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 16,
                          color: AppColors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Divider(color: AppColors.white, thickness: 1),
            const SizedBox(height: 8),
            // Address
            const Text(
              'Địa chỉ:',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              order.ceremonyAddress.toUpperCase(),
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            // Status and time row
            Row(
              children: [
                // Status badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: _statusColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _statusText,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                // Time
                Text(
                  'Có mặt: ${order.ceremonyTime}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
