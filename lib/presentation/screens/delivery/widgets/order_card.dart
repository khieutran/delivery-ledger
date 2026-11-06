import 'package:flutter/material.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/constants/dimensions.dart';
import '../../../../data/models/order_model.dart';

// Note: OrderCard now shows snapshotTemplateName instead of lookup customer
// For full customer details, use OrderRepository.getOrderWithDetails()

/// OrderCard - Displays a single order
/// 
/// Usage:
/// ```dart
/// OrderCard(
///   order: myOrder,
///   orderNumber: 1,
///   onTap: () => showDetails(myOrder),
/// )
/// ```
class OrderCard extends StatelessWidget {
  /// The order to display
  final OrderModel order;
  
  /// Customer name (passed from parent who looked it up)
  final String customerName;
  
  /// Order number (1, 2, 3...)
  final int orderNumber;
  
  /// Callback when card is tapped
  final VoidCallback? onTap;
  
  /// Callback when long pressed (for delete/edit menu)
  final VoidCallback? onLongPress;

  const OrderCard({
    super.key,
    required this.order,
    required this.customerName,
    required this.orderNumber,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppDimensions.paddingM,
        vertical: AppDimensions.paddingS,
      ),
      elevation: AppDimensions.cardElevation,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.paddingM),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row: Order # and Status
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Order number badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.paddingS,
                      vertical: AppDimensions.paddingXS,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.darkBlue,
                      borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                    ),
                    child: Text(
                      'ĐƠN #$orderNumber',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: AppDimensions.fontCaption,
                      ),
                    ),
                  ),
                  
                  // Status badge
                  _StatusBadge(status: order.status),
                ],
              ),
              
              const SizedBox(height: AppDimensions.paddingS),
              
              // Customer name
              Text(
                customerName,
                style: const TextStyle(
                  fontSize: AppDimensions.fontTitle,
                  fontWeight: FontWeight.bold,
                  color: AppColors.black,
                ),
              ),
              
              const SizedBox(height: AppDimensions.paddingXS),
              
              // Package name - now using snapshotTemplateName
              Text(
                order.snapshotTemplateName,
                style: const TextStyle(
                  fontSize: AppDimensions.fontBody,
                  color: AppColors.darkBlue,
                  fontWeight: FontWeight.w500,
                ),
              ),
              
              const SizedBox(height: AppDimensions.paddingS),
              
              // Time and Address row
              Row(
                children: [
                  // Time
                  const Icon(
                    Icons.access_time,
                    size: AppDimensions.iconS,
                    color: AppColors.grey,
                  ),
                  const SizedBox(width: AppDimensions.paddingXS),
                  Text(
                    order.ceremonyTime,
                    style: const TextStyle(
                      fontSize: AppDimensions.fontCaption,
                      color: AppColors.darkGrey,
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: AppDimensions.paddingXS),
              
              // Address
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.location_on,
                    size: AppDimensions.iconS,
                    color: AppColors.grey,
                  ),
                  const SizedBox(width: AppDimensions.paddingXS),
                  Expanded(
                    child: Text(
                      order.ceremonyAddress,
                      style: const TextStyle(
                        fontSize: AppDimensions.fontCaption,
                        color: AppColors.darkGrey,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: AppDimensions.paddingS),
              
              // Divider
              const Divider(height: 1),
              
              const SizedBox(height: AppDimensions.paddingS),
              
              // Price row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Deposit
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Đã cọc',
                        style: TextStyle(
                          fontSize: AppDimensions.fontCaption,
                          color: AppColors.grey,
                        ),
                      ),
                      Text(
                        _formatCurrency(order.deposit),
                        style: const TextStyle(
                          fontSize: AppDimensions.fontBody,
                          color: AppColors.success,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  
                  // Remaining
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'Còn thu',
                        style: TextStyle(
                          fontSize: AppDimensions.fontCaption,
                          color: AppColors.grey,
                        ),
                      ),
                      Text(
                        _formatCurrency(order.remaining),
                        style: const TextStyle(
                          fontSize: AppDimensions.fontBody,
                          color: AppColors.error,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  
                  // Total
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'Tổng',
                        style: TextStyle(
                          fontSize: AppDimensions.fontCaption,
                          color: AppColors.grey,
                        ),
                      ),
                      Text(
                        _formatCurrency(order.totalPrice),
                        style: const TextStyle(
                          fontSize: AppDimensions.fontSubtitle,
                          color: AppColors.darkBlue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Format number as currency
  String _formatCurrency(int amount) {
    return '${amount.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    )}đ';
  }
}

/// Status badge widget
class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color bgColor;
    String label;
    
    switch (status) {
      case 'delivered':
        bgColor = AppColors.success;
        label = 'Đã giao';
        break;
      case 'cancelled':
        bgColor = AppColors.error;
        label = 'Đã hủy';
        break;
      case 'pending':
      default:
        bgColor = AppColors.warning;
        label = 'Chờ giao';
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.paddingS,
        vertical: AppDimensions.paddingXS,
      ),
      decoration: BoxDecoration(
        color: bgColor.withOpacity(0.2),
        borderRadius: BorderRadius.circular(AppDimensions.radiusS),
        border: Border.all(color: bgColor),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: bgColor,
          fontWeight: FontWeight.bold,
          fontSize: AppDimensions.fontCaption,
        ),
      ),
    );
  }
}
