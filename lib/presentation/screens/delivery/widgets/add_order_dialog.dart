// =============================================================================
// FILE: add_order_dialog.dart
// PURPOSE: Dialog for adding new orders (paste text or manual entry)
// =============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/constants/dimensions.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/utils/text_parser.dart';
import '../../../../data/local/database_service.dart';
import '../../../../data/models/order_model.dart';
import '../delivery_viewmodel.dart';

/// Shows dialog for adding new order
/// 
/// Returns true if order was added, false otherwise
Future<bool> showAddOrderDialog(BuildContext context) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => const _AddOrderBottomSheet(),
  );
  return result ?? false;
}

class _AddOrderBottomSheet extends StatefulWidget {
  const _AddOrderBottomSheet();

  @override
  State<_AddOrderBottomSheet> createState() => _AddOrderBottomSheetState();
}

class _AddOrderBottomSheetState extends State<_AddOrderBottomSheet> {
  // Tab: 0 = Paste text, 1 = Manual entry
  int _selectedTab = 0;
  
  // Text controller for paste text
  final _textController = TextEditingController();
  
  // Controllers for manual entry
  final _customerNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _packageController = TextEditingController();
  final _timeController = TextEditingController();
  final _notesController = TextEditingController();
  final _depositController = TextEditingController();
  final _totalController = TextEditingController();
  
  DateTime _selectedDate = DateTime.now();
  
  bool _isParsed = false;

  @override
  void dispose() {
    _textController.dispose();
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
                  'Thêm đơn hàng',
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
          
          // Tab buttons
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppDimensions.paddingM),
            child: Row(
              children: [
                Expanded(
                  child: _TabButton(
                    icon: Icons.content_paste,
                    label: AppStrings.pasteRawText,
                    isSelected: _selectedTab == 0,
                    onTap: () => setState(() => _selectedTab = 0),
                  ),
                ),
                const SizedBox(width: AppDimensions.paddingS),
                Expanded(
                  child: _TabButton(
                    icon: Icons.edit_note,
                    label: AppStrings.choosePackage,
                    isSelected: _selectedTab == 1,
                    onTap: () => setState(() => _selectedTab = 1),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: AppDimensions.paddingM),
          
          // Content
          Expanded(
            child: _selectedTab == 0 ? _buildPasteTextTab() : _buildManualEntryTab(),
          ),
        ],
      ),
    );
  }

  /// Build paste text tab
  Widget _buildPasteTextTab() {
    final viewModel = context.watch<DeliveryViewModel>();
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.paddingM),
      child: Column(
        children: [
          // Text input area
          Expanded(
            child: _isParsed ? _buildParsedPreview() : _buildTextInput(),
          ),
          
          // Error message
          if (viewModel.parseError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppDimensions.paddingS),
              child: Text(
                viewModel.parseError!,
                style: const TextStyle(
                  color: AppColors.error,
                  fontSize: AppDimensions.fontBody,
                ),
              ),
            ),
          
          // Buttons
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppDimensions.paddingM),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        if (_isParsed) {
                          setState(() {
                            _isParsed = false;
                            viewModel.clearParsedOrder();
                          });
                        } else {
                          Navigator.pop(context, false);
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: AppDimensions.paddingM),
                        side: const BorderSide(color: AppColors.grey),
                      ),
                      child: Text(
                        _isParsed ? 'Sửa lại' : AppStrings.cancel,
                        style: const TextStyle(color: AppColors.darkGrey),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppDimensions.paddingM),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isParsed ? _saveOrder : _parseText,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.darkBlue,
                        padding: const EdgeInsets.symmetric(vertical: AppDimensions.paddingM),
                      ),
                      child: Text(
                        _isParsed ? AppStrings.save : AppStrings.parse,
                        style: const TextStyle(color: AppColors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Build text input area
  Widget _buildTextInput() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.lightGrey),
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: TextField(
        controller: _textController,
        maxLines: null,
        expands: true,
        textAlignVertical: TextAlignVertical.top,
        decoration: const InputDecoration(
          hintText: 'Dán văn bản đơn hàng vào đây...\n\n'
              'Ví dụ:\n'
              '💮 XÁC NHẬN ĐƠN HÀNG 💮\n'
              'Name: Chị ABC ;\n'
              'MC: ĐẦY THÁNG BÉ GÁI ;\n'
              'Date: 26/1/2026;\n'
              '...',
          hintStyle: TextStyle(color: AppColors.grey),
          border: InputBorder.none,
          contentPadding: EdgeInsets.all(AppDimensions.paddingM),
        ),
      ),
    );
  }

  /// Build parsed preview
  Widget _buildParsedPreview() {
    final viewModel = context.watch<DeliveryViewModel>();
    final order = viewModel.parsedOrder;
    
    if (order == null) {
      return const Center(child: Text('Không có dữ liệu'));
    }
    
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '✅ Phân tích thành công!',
            style: TextStyle(
              color: AppColors.success,
              fontWeight: FontWeight.bold,
              fontSize: AppDimensions.fontSubtitle,
            ),
          ),
          const SizedBox(height: AppDimensions.paddingM),
          _PreviewField(label: 'Khách hàng', value: order.customerName),
          _PreviewField(label: 'SĐT', value: order.phoneNumber),
          _PreviewField(label: 'Ngày cúng', value: _formatDate(order.ceremonyDate)),
          _PreviewField(label: 'Giờ', value: order.ceremonyTime ?? ''),
          _PreviewField(label: 'Địa chỉ', value: order.ceremonyAddress),
          _PreviewField(label: 'Gói', value: order.packageName ?? ''),
          _PreviewField(label: 'Ghi chú', value: order.notes ?? ''),
          _PreviewField(label: 'Quà tặng', value: order.gifts ?? ''),
          _PreviewField(label: 'Đã cọc', value: '${_formatCurrency(order.deposit)}đ'),
          _PreviewField(label: 'Tổng tiền', value: '${_formatCurrency(order.totalPrice)}đ'),
          _PreviewField(label: 'Còn lại', value: '${_formatCurrency(order.totalPrice - order.deposit)}đ'),
        ],
      ),
    );
  }

  /// Parse the text
  void _parseText() {
    final viewModel = context.read<DeliveryViewModel>();
    final success = viewModel.parseOrderText(_textController.text);
    
    if (success) {
      setState(() => _isParsed = true);
    }
  }

  /// Save the order
  Future<void> _saveOrder() async {
    final viewModel = context.read<DeliveryViewModel>();
    final success = await viewModel.saveParsedOrder();
    
    if (success && mounted) {
      Navigator.pop(context, true);
    }
  }

  /// Build manual entry tab
  Widget _buildManualEntryTab() {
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
                controller: TextEditingController(text: _formatDate(_selectedDate)),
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
          
          // Save button
          SafeArea(
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saveManualOrder,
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
          
          const SizedBox(height: AppDimensions.paddingM),
        ],
      ),
    );
  }

  /// Build text field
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

  /// Pick date
  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    
    if (date != null) {
      setState(() => _selectedDate = date);
    }
  }

  /// Save manual order
  Future<void> _saveManualOrder() async {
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
    
    // Generate a temporary customer ID for manual entry
    // In production, you should select/create a customer first
    final tempCustomerId = DatabaseService.generateId();
    
    final order = OrderModel(
      id: DatabaseService.generateId(),
      customerId: tempCustomerId,
      snapshotTemplateName: _packageController.text,
      ceremonyDate: _selectedDate,
      ceremonyTime: _timeController.text,
      ceremonyAddress: _addressController.text,
      importantNote: _notesController.text,
      deposit: int.tryParse(_depositController.text.replaceAll(RegExp(r'[^\d]'), '')) ?? 0,
      totalPrice: int.tryParse(_totalController.text.replaceAll(RegExp(r'[^\d]'), '')) ?? 0,
      // Snapshot for display purposes
      snapshotCustomerName: _customerNameController.text,
      snapshotPhoneNumber: _phoneController.text,
    );
    
    final viewModel = context.read<DeliveryViewModel>();
    final success = await viewModel.saveOrder(order);
    
    if (success && mounted) {
      Navigator.pop(context, true);
    }
  }

  /// Format date
  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
           '${date.month.toString().padLeft(2, '0')}/'
           '${date.year}';
  }

  /// Format currency
  String _formatCurrency(int amount) {
    return amount.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
  }
}

/// Tab button widget
class _TabButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _TabButton({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppDimensions.paddingM),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.darkBlue : AppColors.lightGrey,
          borderRadius: BorderRadius.circular(AppDimensions.radiusS),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: AppDimensions.iconM,
              color: isSelected ? AppColors.white : AppColors.darkGrey,
            ),
            const SizedBox(width: AppDimensions.paddingS),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? AppColors.white : AppColors.darkGrey,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Preview field widget
class _PreviewField extends StatelessWidget {
  final String label;
  final String value;

  const _PreviewField({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();
    
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.paddingS),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(
                color: AppColors.grey,
                fontSize: AppDimensions.fontBody,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.black,
                fontSize: AppDimensions.fontBody,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
