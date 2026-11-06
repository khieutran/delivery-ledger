// =============================================================================
// FILE: delivery_screen.dart
// PURPOSE: Main screen for managing today's deliveries
// =============================================================================
//
// LAYOUT:
// - Header: "SO GIAO HANG" (dark blue, white text)
// - Body: Date picker + Orders list (light blue background)
// - Footer: Navigation buttons
// =============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/dimensions.dart';
import '../../../core/constants/strings.dart';
import '../../widgets/app_header.dart';
import 'delivery_viewmodel.dart';
import 'widgets/order_card.dart';
import 'widgets/add_order_dialog.dart';

/// DeliveryScreen - Shows today's orders for delivery
class DeliveryScreen extends StatefulWidget {
  const DeliveryScreen({super.key});

  @override
  State<DeliveryScreen> createState() => _DeliveryScreenState();
}

class _DeliveryScreenState extends State<DeliveryScreen> {
  @override
  void initState() {
    super.initState();
    // Load orders when screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DeliveryViewModel>().initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Header
      appBar: const AppHeader(title: AppStrings.appTitle),
      
      // Body with light blue background
      backgroundColor: AppColors.lightBlue,
      
      body: Consumer<DeliveryViewModel>(
        builder: (context, viewModel, child) {
          return Column(
            children: [
              // Date selector and Add button row
              _buildTopBar(viewModel),
              
              // Orders list
              Expanded(
                child: viewModel.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : viewModel.hasOrders
                        ? _buildOrdersList(viewModel)
                        : _buildEmptyState(),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Build top bar with date picker and add button
  Widget _buildTopBar(DeliveryViewModel viewModel) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.paddingM),
      color: AppColors.lightBlue,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Date picker button
          InkWell(
            onTap: () => _showDatePicker(viewModel),
            borderRadius: BorderRadius.circular(AppDimensions.radiusS),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.paddingM,
                vertical: AppDimensions.paddingS,
              ),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.cardShadow,
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_today,
                    size: AppDimensions.iconM,
                    color: AppColors.darkBlue,
                  ),
                  const SizedBox(width: AppDimensions.paddingS),
                  Text(
                    viewModel.formattedDate,
                    style: const TextStyle(
                      fontSize: AppDimensions.fontBody,
                      fontWeight: FontWeight.w500,
                      color: AppColors.darkBlue,
                    ),
                  ),
                  if (viewModel.isToday) ...[
                    const SizedBox(width: AppDimensions.paddingS),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.paddingXS,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.success,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'Hôm nay',
                        style: TextStyle(
                          color: AppColors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          
          // Add order button
          ElevatedButton.icon(
            onPressed: () => _showAddOrderDialog(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.darkBlue,
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.paddingM,
                vertical: AppDimensions.paddingS,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusS),
              ),
            ),
            icon: const Icon(Icons.add, color: AppColors.white),
            label: const Text(
              AppStrings.addOrder,
              style: TextStyle(color: AppColors.white),
            ),
          ),
        ],
      ),
    );
  }

  /// Build orders list
  Widget _buildOrdersList(DeliveryViewModel viewModel) {
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: AppDimensions.paddingXL),
      itemCount: viewModel.orders.length,
      itemBuilder: (context, index) {
        final order = viewModel.orders[index];
        return OrderCard(
          order: order,
          orderNumber: index + 1,
          customerName: viewModel.getCustomerName(order.customerId),
          onTap: () => _showOrderDetails(order),
          onLongPress: () => _showOrderOptions(order),
        );
      },
    );
  }

  /// Build empty state
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 80,
            color: AppColors.grey.withOpacity(0.5),
          ),
          const SizedBox(height: AppDimensions.paddingM),
          Text(
            AppStrings.noOrders,
            style: TextStyle(
              fontSize: AppDimensions.fontSubtitle,
              color: AppColors.grey,
            ),
          ),
          const SizedBox(height: AppDimensions.paddingM),
          ElevatedButton.icon(
            onPressed: () => _showAddOrderDialog(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.darkBlue,
            ),
            icon: const Icon(Icons.add, color: AppColors.white),
            label: const Text(
              'Thêm đơn đầu tiên',
              style: TextStyle(color: AppColors.white),
            ),
          ),
        ],
      ),
    );
  }

  /// Show date picker
  Future<void> _showDatePicker(DeliveryViewModel viewModel) async {
    final date = await showDatePicker(
      context: context,
      initialDate: viewModel.selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.darkBlue,
              onPrimary: AppColors.white,
              surface: AppColors.white,
              onSurface: AppColors.black,
            ),
          ),
          child: child!,
        );
      },
    );
    
    if (date != null) {
      viewModel.selectDate(date);
    }
  }

  /// Show add order dialog
  Future<void> _showAddOrderDialog() async {
    final added = await showAddOrderDialog(context);
    
    if (added && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(AppStrings.orderSaved),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  /// Show order details
  void _showOrderDetails(order) {
    // TODO: Implement order details screen
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(order.customerName),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('📦 ${order.packageName}'),
              Text('📞 ${order.phoneNumber}'),
              Text('📍 ${order.address}'),
              Text('⏰ ${order.ceremonyTime}'),
              const Divider(),
              Text('📝 ${order.notes}'),
              if (order.gifts.isNotEmpty) Text('🎁 ${order.gifts}'),
              const Divider(),
              Text('💰 Tổng: ${_formatCurrency(order.totalPrice)}đ'),
              Text('💵 Đã cọc: ${_formatCurrency(order.deposit)}đ'),
              Text('💳 Còn lại: ${_formatCurrency(order.remaining)}đ'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(AppStrings.close),
          ),
        ],
      ),
    );
  }

  /// Show order options (edit, delete)
  void _showOrderOptions(order) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.check_circle, color: AppColors.success),
              title: const Text('Đánh dấu đã giao'),
              onTap: () {
                Navigator.pop(context);
                context.read<DeliveryViewModel>().markDelivered(order.id);
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit, color: AppColors.blue),
              title: const Text(AppStrings.edit),
              onTap: () {
                Navigator.pop(context);
                // TODO: Implement edit
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: AppColors.error),
              title: const Text(AppStrings.delete),
              onTap: () {
                Navigator.pop(context);
                _confirmDelete(order);
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Confirm delete
  void _confirmDelete(order) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa đơn hàng?'),
        content: Text('Bạn có chắc muốn xóa đơn của ${order.customerName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(AppStrings.cancel),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.read<DeliveryViewModel>().deleteOrder(order.id);
            },
            child: const Text(
              AppStrings.delete,
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  String _formatCurrency(int amount) {
    return amount.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
  }
}
