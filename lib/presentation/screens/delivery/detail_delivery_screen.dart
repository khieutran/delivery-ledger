import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/colors.dart';
import '../../../core/utils/fee_calculator.dart';
import '../../../core/utils/phone_launcher.dart';
import '../../../data/models/order_model.dart';
import '../../widgets/app_header.dart';
import 'delivery_viewmodel.dart';

/// DetailDeliveryScreen - Order detail screen matching reference design
class DetailDeliveryScreen extends StatefulWidget {
  final OrderModel order;
  final String customerName;
  final String? customerPhone;

  const DetailDeliveryScreen({
    super.key,
    required this.order,
    required this.customerName,
    this.customerPhone,
  });

  @override
  State<DetailDeliveryScreen> createState() => _DetailDeliveryScreenState();
}

class _DetailDeliveryScreenState extends State<DetailDeliveryScreen> {
  // Image states
  String? _imageBefore;
  String? _imageDuring;
  String? _imageAfter;

  // Pricing
  double _distanceKm = 0;
  int _tip = 0;
  int _orderSequence = 1;
  bool _isSaving = false;

  // Controllers
  final _distanceController = TextEditingController();
  final _tipController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadPricing());
  }

  /// Đơn đã giao hiện số đã lưu; đơn chưa giao hiện tiền đơn dự kiến.
  Future<void> _loadPricing() async {
    final viewModel = context.read<DeliveryViewModel>();
    final delivery = await viewModel.getDelivery(widget.order.id!);
    final isSaved = _isCompleted && delivery != null;
    final sequence = isSaved
        ? delivery.orderSequence
        : await viewModel.nextOrderSequence(widget.order.ceremonyDate);

    if (!mounted) return;
    setState(() {
      _orderSequence = sequence;
      if (isSaved) {
        _distanceKm = delivery.distanceKm;
        _tip = delivery.tip;
      }
    });
  }

  @override
  void dispose() {
    _distanceController.dispose();
    _tipController.dispose();
    super.dispose();
  }

  bool get _isCompleted {
    final status = widget.order.status.toLowerCase();
    return status.contains('delivered') || status.contains('completed');
  }

  int get _orderFee => FeeCalculator.calculateOrderFee(_orderSequence);

  int get _distanceFee => FeeCalculator.calculateDistanceFee(_distanceKm);

  int get _totalIncome => _orderFee + _distanceFee + _tip;

  String get _statusText {
    final status = widget.order.status.toLowerCase();
    if (status.contains('delivered') || status.contains('completed')) {
      return 'Đã Giao Thành Công ✓';
    } else if (status.contains('confirmed') || status.contains('progress')) {
      return 'Đang Giao';
    }
    return 'Chờ Giao';
  }

  Color get _statusColor {
    final status = widget.order.status.toLowerCase();
    if (status.contains('delivered') || status.contains('completed')) {
      return const Color(0xFF90EE90); // Light green
    } else if (status.contains('confirmed') || status.contains('progress')) {
      return const Color(0xFFFFD700); // Gold
    }
    return AppColors.grey;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF4A90B8), // Blue background matching reference
      body: Column(
        children: [
          // Header
          _buildHeader(),
          
          // Content
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // Customer info section
                  _buildCustomerSection(),
                  
                  const SizedBox(height: 16),
                  
                  // Image section
                  _buildImageSection(),
                  
                  const SizedBox(height: 16),
                  
                  // Pricing section
                  _buildPricingSection(),
                  
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
          
          // Bottom buttons
          _buildBottomBar(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 48, 16, 12),
      color: const Color(0xFFE8F4F8),
      child: Row(
        children: [
          // Back button
          IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.black),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: 8),
          // Customer name
          Expanded(
            child: Text(
              'Khách hàng: ${widget.customerName.toUpperCase()}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.black,
              ),
            ),
          ),
          // Date
          Text(
            _formatDate(widget.order.ceremonyDate),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.black,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF4A90B8),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Customer info rows
          _InfoRow(
            label: 'Khách Hàng:',
            value: widget.customerName,
          ),
          _InfoRow(
            label: 'SĐT:',
            value: widget.customerPhone ?? widget.order.snapshotPhoneNumber ?? 'N/A',
            isPhone: true,
          ),
          _InfoRow(
            label: 'Địa Chỉ:',
            value: widget.order.ceremonyAddress,
          ),
          _InfoRow(
            label: 'Loại Cúng:',
            value: widget.order.snapshotTemplateName,
          ),
          _InfoRow(
            label: 'Gói Cúng:',
            value: widget.order.snapshotTemplateName,
            isLink: true,
          ),
          _InfoRow(
            label: 'Giờ Cúng:',
            value: widget.order.ceremonyTime,
          ),
          _InfoRow(
            label: 'Giờ Có Mặt:',
            value: widget.order.ceremonyTime,
          ),
          if (widget.order.importantNote.isNotEmpty)
            _InfoRow(
              label: 'Note:',
              value: widget.order.importantNote,
              isNote: true,
            ),
          const SizedBox(height: 8),
          // Status
          Row(
            children: [
              const SizedBox(
                width: 100,
                child: Text(
                  'Trạng Thái:',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.white,
                  ),
                ),
              ),
              Text(
                _statusText,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: _statusColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildImageSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF4A90B8),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Hình Ảnh:',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.white,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ImageSlot(
                  label: 'Ảnh Trước',
                  imagePath: _imageBefore,
                  isReadOnly: _isCompleted,
                  onTap: () => _captureImage('before'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ImageSlot(
                  label: 'Ảnh Giữa',
                  imagePath: _imageDuring,
                  isReadOnly: _isCompleted,
                  onTap: () => _captureImage('during'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ImageSlot(
                  label: 'Ảnh Sau',
                  imagePath: _imageAfter,
                  isReadOnly: _isCompleted,
                  onTap: () => _captureImage('after'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPricingSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF4A90B8),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Price rows
          _PriceRow(
            label: 'Tiền Đơn:',
            value: '${FeeCalculator.formatCurrency(_orderFee)} (${_orderSequence == 1 ? 'Đơn Đầu' : 'Đơn #$_orderSequence'})',
            isTotal: false,
          ),
          if (!_isCompleted) ...[
            // Distance input
            Row(
              children: [
                const SizedBox(
                  width: 100,
                  child: Text(
                    'Tiền KM:',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.white,
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8E8E8),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: TextField(
                      controller: _distanceController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: 'Nhập KM ...',
                        hintStyle: TextStyle(color: AppColors.grey, fontSize: 12),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                      style: const TextStyle(fontSize: 12),
                      onChanged: (value) {
                        setState(() {
                          _distanceKm = _parseDistance(value) ?? 0;
                        });
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Tip input
            Row(
              children: [
                const SizedBox(
                  width: 100,
                  child: Text(
                    'Tip:',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.white,
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8E8E8),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: TextField(
                      controller: _tipController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: 'Nhập tiền (Nếu có) ...',
                        hintStyle: TextStyle(color: AppColors.grey, fontSize: 12),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                      style: const TextStyle(fontSize: 12),
                      onChanged: (value) {
                        setState(() {
                          _tip = int.tryParse(value.replaceAll(RegExp(r'[^\d]'), '')) ?? 0;
                        });
                      },
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            _PriceRow(
              label: 'Tiền KM:',
              value: '${FeeCalculator.formatCurrency(_distanceFee)} (${_distanceKm.toStringAsFixed(0)} KM)',
              isTotal: false,
            ),
            _PriceRow(
              label: 'Tip:',
              value: FeeCalculator.formatCurrency(_tip),
              isTotal: false,
            ),
          ],
          const Divider(color: AppColors.white, thickness: 1),
          _PriceRow(
            label: 'Tổng:',
            value: FeeCalculator.formatCurrency(_totalIncome),
            isTotal: true,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: const Color(0xFF4A90B8),
      child: SafeArea(
        child: Row(
          children: [
            // Back button
            Expanded(
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF8C00), // Orange
                  foregroundColor: AppColors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  _isCompleted ? 'HOÀN TẤT XEM' : 'TRỞ VỀ',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            if (!_isCompleted) ...[
              const SizedBox(width: 12),
              // Complete button
              Expanded(
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _completeDelivery,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF8C00), // Orange
                    foregroundColor: AppColors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'HOÀN THÀNH ĐƠN',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Chấp nhận cả dấu phẩy thập phân: "12,5" -> 12.5
  double? _parseDistance(String value) {
    return double.tryParse(value.trim().replaceAll(',', '.'));
  }

  void _captureImage(String type) {
    setState(() {
      switch (type) {
        case 'before':
          _imageBefore = 'captured_before.jpg';
          break;
        case 'during':
          _imageDuring = 'captured_during.jpg';
          break;
        case 'after':
          _imageAfter = 'captured_after.jpg';
          break;
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã chụp ảnh $type'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  Future<void> _completeDelivery() async {
    final distance = _parseDistance(_distanceController.text);
    if (distance == null || distance < 0) {
      _showError('Vui lòng nhập số km trước khi hoàn thành đơn');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hoàn thành đơn?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Khách hàng: ${widget.customerName}'),
            Text('Tổng thu nhập: ${FeeCalculator.formatCurrency(_totalIncome)}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isSaving = true);
    final saved = await context.read<DeliveryViewModel>().completeDelivery(
      order: widget.order,
      distanceKm: distance,
      tip: _tip,
    );
    if (!mounted) return;

    if (saved) {
      Navigator.pop(context, true);
    } else {
      setState(() => _isSaving = false);
      _showError('Không thể lưu đơn, vui lòng thử lại');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.error),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
}

/// Info row widget
class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isPhone;
  final bool isLink;
  final bool isNote;

  const _InfoRow({
    required this.label,
    required this.value,
    this.isPhone = false,
    this.isLink = false,
    this.isNote = false,
  });

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.white,
              ),
            ),
          ),
          Expanded(
            child: isPhone
                ? GestureDetector(
                    onTap: () {
                      PhoneLauncher.dial(value);
                    },
                    child: Text(
                      value,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.white,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  )
                : isLink
                    ? GestureDetector(
                        onTap: () {
                          // TODO: Show package details
                        },
                        child: Text(
                          value,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.white,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      )
                    : isNote
                        ? Text(
                            value,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFFFF6B6B), // Red for notes
                            ),
                          )
                        : Text(
                            value,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.white,
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

/// Price row widget
class _PriceRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isTotal;

  const _PriceRow({
    required this.label,
    required this.value,
    this.isTotal = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isTotal ? const Color(0xFF90EE90) : AppColors.white,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
                color: isTotal ? const Color(0xFF90EE90) : AppColors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Image slot widget
class _ImageSlot extends StatelessWidget {
  final String label;
  final String? imagePath;
  final bool isReadOnly;
  final VoidCallback? onTap;

  const _ImageSlot({
    required this.label,
    this.imagePath,
    this.isReadOnly = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = imagePath != null;

    return GestureDetector(
      onTap: isReadOnly ? null : onTap,
      child: Container(
        height: 80,
        decoration: BoxDecoration(
          color: hasImage ? const Color(0xFF90D5A8) : const Color(0xFFE8E8E8),
          borderRadius: BorderRadius.circular(8),
        ),
        child: hasImage
            ? Center(
                child: Icon(
                  Icons.image,
                  size: 32,
                  color: AppColors.success,
                ),
              )
            : Center(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.black,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
      ),
    );
  }
}
