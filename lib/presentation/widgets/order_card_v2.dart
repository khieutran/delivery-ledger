// =============================================================================
// FILE: order_card_v2.dart
// PURPOSE: Improved order card with better visual hierarchy
// =============================================================================

import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../core/theme/design_tokens.dart';
import '../../data/models/order_model.dart';
import 'status_badge.dart';

/// OrderCardV2 - Redesigned order card with time-first hierarchy
/// 
/// Visual hierarchy:
/// 1. Time (top-right, prominent)
/// 2. Customer name + Package
/// 3. Address
/// 4. Status badge
/// 
/// Features:
/// - Left color stripe indicating status
/// - Time badge with clock icon
/// - Clean typography
/// - Proper spacing
class OrderCardV2 extends StatelessWidget {
  final OrderModel order;
  final String customerName;
  final int orderNumber;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const OrderCardV2({
    super.key,
    required this.order,
    required this.customerName,
    required this.orderNumber,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final status = _getOrderStatus();
    final stripeColor = _getStripeColor(status);
    
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: ComponentTokens.cardSpacing / 2,
      ),
      child: Material(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(ComponentTokens.cardRadius),
        elevation: ComponentTokens.cardElevation,
        shadowColor: AppColors.cardShadow,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(ComponentTokens.cardRadius),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(ComponentTokens.cardRadius),
              border: Border(
                left: BorderSide(
                  color: stripeColor,
                  width: ComponentTokens.cardStripeWidth,
                ),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Row 1: Customer name + Time badge
                  _buildHeaderRow(),
                  
                  const SizedBox(height: 8),
                  
                  // Row 2: Package name
                  _buildPackageRow(),
                  
                  const SizedBox(height: 8),
                  
                  // Row 3: Address
                  _buildAddressRow(),
                  
                  const SizedBox(height: 12),
                  
                  // Row 4: Status badge
                  _buildStatusRow(status),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Customer name
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Khách hàng',
                style: AppTypography.caption,
              ),
              const SizedBox(height: 2),
              Text(
                customerName,
                style: AppTypography.h3.copyWith(
                  color: AppColors.darkBlue,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        
        const SizedBox(width: 12),
        
        // Time badge (prominent)
        TimeBadge(time: _formatTime(order.ceremonyTime)),
      ],
    );
  }

  Widget _buildPackageRow() {
    return Row(
      children: [
        Text(
          'Gói cúng:',
          style: AppTypography.caption,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            order.snapshotTemplateName,
            style: AppTypography.body2.copyWith(
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildAddressRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.location_on_outlined,
          size: 16,
          color: AppColors.grey,
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            order.ceremonyAddress,
            style: AppTypography.body2,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusRow(OrderStatus status) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Order number (optional display)
        Text(
          'Đơn #$orderNumber',
          style: AppTypography.caption,
        ),
        
        // Status badge
        StatusBadge(status: status),
      ],
    );
  }

  OrderStatus _getOrderStatus() {
    final statusLower = order.status.toLowerCase();
    if (statusLower.contains('delivered') || statusLower.contains('completed') || statusLower.contains('đã')) {
      return OrderStatus.completed;
    } else if (statusLower.contains('progress') || statusLower.contains('delivering') || statusLower.contains('đang')) {
      return OrderStatus.inProgress;
    }
    return OrderStatus.pending;
  }

  Color _getStripeColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return OrderStateTokens.pendingColor;
      case OrderStatus.inProgress:
        return OrderStateTokens.inProgressColor;
      case OrderStatus.completed:
        return OrderStateTokens.completedColor;
    }
  }

  String _formatTime(String time) {
    // Clean up time format if needed
    if (time.isEmpty) return '--:--';
    
    // If already formatted, return as-is
    if (time.contains('AM') || time.contains('PM') || time.contains('A.M') || time.contains('P.M')) {
      return time;
    }
    
    // Add AM/PM if not present (assume morning for early times)
    final parts = time.split(':');
    if (parts.isNotEmpty) {
      final hour = int.tryParse(parts[0].replaceAll(RegExp(r'[^\d]'), '')) ?? 0;
      if (hour < 12) {
        return '$time AM';
      }
    }
    
    return time;
  }
}

/// Compact version of order card for lists with many items
class OrderCardCompact extends StatelessWidget {
  final OrderModel order;
  final String customerName;
  final int orderNumber;
  final VoidCallback? onTap;

  const OrderCardCompact({
    super.key,
    required this.order,
    required this.customerName,
    required this.orderNumber,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final status = _getOrderStatus();
    final stripeColor = _getStripeColor(status);
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        elevation: 1,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border(
                left: BorderSide(color: stripeColor, width: 3),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                // Order number
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: AppColors.lightBlue,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$orderNumber',
                    style: AppTypography.badge.copyWith(
                      color: AppColors.darkBlue,
                    ),
                  ),
                ),
                
                const SizedBox(width: 12),
                
                // Customer + Package
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        customerName,
                        style: AppTypography.body2.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        order.snapshotTemplateName,
                        style: AppTypography.caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(width: 8),
                
                // Time
                Text(
                  order.ceremonyTime,
                  style: AppTypography.body2.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.darkBlue,
                  ),
                ),
                
                const SizedBox(width: 8),
                
                // Status
                StatusBadge(status: status, showIcon: false, compact: true),
              ],
            ),
          ),
        ),
      ),
    );
  }

  OrderStatus _getOrderStatus() {
    final statusLower = order.status.toLowerCase();
    if (statusLower.contains('delivered') || statusLower.contains('completed')) {
      return OrderStatus.completed;
    } else if (statusLower.contains('progress') || statusLower.contains('delivering')) {
      return OrderStatus.inProgress;
    }
    return OrderStatus.pending;
  }

  Color _getStripeColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return OrderStateTokens.pendingColor;
      case OrderStatus.inProgress:
        return OrderStateTokens.inProgressColor;
      case OrderStatus.completed:
        return OrderStateTokens.completedColor;
    }
  }
}
