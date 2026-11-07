import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/constants/dimensions.dart';
import '../../../../core/constants/strings.dart';
import '../../../../data/models/order_model.dart';
import '../delivery_viewmodel.dart';

/// Shows dialog for editing an existing order
/// 
/// Returns true if order was updated, false otherwise
Future<bool> showEditOrderDialog(BuildContext context, OrderModel order) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _EditOrderBottomSheet(order: order),
  );
  return result ?? false;
}

class _EditOrderBottomSheet extends StatefulWidget {
  final OrderModel order;

  const _EditOrderBottomSheet({required this.order});

  @override
  State<_EditOrderBottomSheet> createState() => _EditOrderBottomSheetState();
}

class _EditOrderBottomSheetState extends State<_EditOrderBottomSheet> {
  // Controllers
  late TextEditingController _customerNameController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;
  late TextEditingController _packageController;
  late TextEditingController _timeController;
  late TextEditingController _notesController;
  late TextEditingController _depositController;
  late TextEditingController _totalController;

  DateTime? _selectedDate;
  String? _selectedStatus;

  @override
  void initState() {
    super.initState();
    _customerNameController = TextEditingController(text: widget.order.snapshotCustomerName ?? '');
    _phoneController = TextEditingController(text: widget.order.snapshotPhoneNumber ?? '');
    _addressController = TextEditingController(text: widget.order.ceremonyAddress);
    _packageController = TextEditingController(text: widget.order.snapshotTemplateName);
    _timeController = TextEditingController(text: widget.order.ceremonyTime);
    _notesController = TextEditingController(text: widget.order.importantNote);
    _depositController = TextEditingController(text: widget.order.deposit.toString());
    _totalController = TextEditingController(text: widget.order.totalPrice.toString());
    _selectedDate = widget.order.ceremonyDate;
    _selectedStatus = widget.order.status;
  }

  @override
  void dispose() {
    _customerNameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _packageController.dispose();
    _timeController.dispose();
    _notesController.dispose();
    _depositController.dispose();
    _totalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(AppDimensions.radiusL),
          topRight: Radius.circular(AppDimensions.radiusL),
        ),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: AppDimensions.paddingS),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.lightGrey,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.all(AppDimensions.paddingM),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Chỉnh sửa đơn hàng',
                  style: TextStyle(
                    fontSize: AppDimensions.fontHeader,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context, false),
                ),
              ],
            ),
          ),

          // Form content
          Expanded(
            child: _buildForm(),
          ),

          // Save button
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.paddingM),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saveOrder,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.darkBlue,
                    padding: const EdgeInsets.symmetric(vertical: AppDimensions.paddingM),
                  ),
                  child: const Text(
                    AppStrings.save,
                    style: TextStyle(color: AppColors.white),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.paddingM),
      child: Column(
        children: [
          _buildTextField(
            controller: _customerNameController,
            label: AppStrings.customerName,
            hint: 'Nhập tên khách hàng',
          ),
          _buildTextField(
            controller: _phoneController,
            label: AppStrings.phoneNumber,
            hint: '0123456789',
            keyboardType: TextInputType.phone,
          ),
          // Date picker
          GestureDetector(
            onTap: _pickDate,
            child: AbsorbPointer(
              child: _buildTextField(
                controller: TextEditingController(text: _formatDate(_selectedDate!)),
                label: AppStrings.ceremonyDate,
                hint: 'Chọn ngày',
                suffixIcon: const Icon(Icons.calendar_today),
              ),
            ),
          ),
          _buildTextField(
            controller: _timeController,
            label: AppStrings.ceremonyTime,
            hint: '9H00',
          ),
          _buildTextField(
            controller: _addressController,
            label: AppStrings.address,
            hint: 'Nhập địa chỉ đầy đủ',
            maxLines: 2,
          ),
          _buildTextField(
            controller: _packageController,
            label: AppStrings.packageName,
            hint: 'VD: ĐẦY THÁNG BÉ GÁI',
          ),
          _buildTextField(
            controller: _notesController,
            label: AppStrings.notes,
            hint: 'Ghi chú thêm',
            maxLines: 3,
          ),
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  controller: _depositController,
                  label: AppStrings.deposit,
                  hint: '200000',
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: AppDimensions.paddingM),
              Expanded(
                child: _buildTextField(
                  controller: _totalController,
                  label: AppStrings.totalPrice,
                  hint: '1840000',
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.paddingM),
          // Status selector
          // Đơn đã giao có thu nhập đi kèm nên không đổi trạng thái ở đây
          if (widget.order.status != OrderModel.statusDelivered) _buildStatusSelector(),
          const SizedBox(height: AppDimensions.paddingM),
        ],
      ),
    );
  }

  Widget _buildStatusSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Trạng thái:',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: AppDimensions.fontBody,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            _StatusChip(
              label: 'Chờ giao',
              isSelected: _selectedStatus == OrderModel.statusPending,
              color: AppColors.grey,
              onTap: () => setState(() => _selectedStatus = OrderModel.statusPending),
            ),
            _StatusChip(
              label: 'Đang giao',
              isSelected: _selectedStatus == OrderModel.statusConfirmed,
              color: AppColors.warning,
              onTap: () => setState(() => _selectedStatus = OrderModel.statusConfirmed),
            ),
            _StatusChip(
              label: 'Đã hủy',
              isSelected: _selectedStatus == OrderModel.statusCancelled,
              color: AppColors.error,
              onTap: () => setState(() => _selectedStatus = OrderModel.statusCancelled),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType? keyboardType,
    int maxLines = 1,
    Widget? suffixIcon,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.paddingM),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          suffixIcon: suffixIcon,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusS),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusS),
            borderSide: const BorderSide(color: AppColors.darkBlue, width: 2),
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate!,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (date != null) {
      setState(() => _selectedDate = date);
    }
  }

  Future<void> _saveOrder() async {
    // Validate required fields
    if (_customerNameController.text.isEmpty ||
        _addressController.text.isEmpty ||
        _packageController.text.isEmpty ||
        _totalController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.emptyField)),
      );
      return;
    }

    final deposit = int.tryParse(_depositController.text.replaceAll(RegExp(r'[^\d]'), '')) ?? 0;
    final totalPrice = int.tryParse(_totalController.text.replaceAll(RegExp(r'[^\d]'), '')) ?? 0;

    final updatedOrder = widget.order.copyWith(
      snapshotCustomerName: _customerNameController.text,
      snapshotPhoneNumber: _phoneController.text,
      ceremonyDate: _selectedDate!,
      ceremonyTime: _timeController.text,
      ceremonyAddress: _addressController.text,
      snapshotTemplateName: _packageController.text,
      importantNote: _notesController.text,
      deposit: deposit,
      totalPrice: totalPrice,
      status: _selectedStatus,
    );

    final viewModel = context.read<DeliveryViewModel>();
    final success = await viewModel.updateOrder(updatedOrder);

    if (success && mounted) {
      Navigator.pop(context, true);
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  const _StatusChip({
    required this.label,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color : color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppColors.white : color,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
