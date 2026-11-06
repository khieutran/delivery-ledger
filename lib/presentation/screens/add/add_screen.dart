import 'package:flutter/material.dart';
import '../../../core/utils/phone_launcher.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/colors.dart';
import '../../../core/utils/text_parser.dart';
import '../../widgets/app_header.dart';
import '../delivery/delivery_viewmodel.dart';

/// AddScreen - Add new order screen matching reference design
/// 
/// Features:
/// - Paste text area for order input
/// - Parse button
/// - Light blue preview box with bullet points
/// - Phone numbers as blue links
/// - Package name as blue link
/// - Price in green, deposit in orange
class AddScreen extends StatefulWidget {
  const AddScreen({super.key});

  @override
  State<AddScreen> createState() => _AddScreenState();
}

class _AddScreenState extends State<AddScreen> {
  final _textController = TextEditingController();
  bool _isParsed = false;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppHeader(
        title: 'THÊM ĐƠN MỚI',
        showBackButton: false,
      ),
      backgroundColor: AppColors.white,
      body: Column(
        children: [
          // Success message
          if (_isParsed)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: AppColors.white,
              child: Row(
                children: [
                  const Text(
                    'Phân tích thành công',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.black,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.check_circle,
                    size: 18,
                    color: AppColors.success,
                  ),
                ],
              ),
            ),

          // Content area
          Expanded(
            child: _isParsed ? _buildParsedPreview() : _buildTextInput(),
          ),

          // Bottom buttons
          if (!_isParsed)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _parseText,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.blue,
                      foregroundColor: AppColors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Phân tích',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
            ),
          if (_isParsed)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _resetParsed,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text('Làm lại'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _saveOrder,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.blue,
                          foregroundColor: AppColors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text('Lưu đơn'),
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

  void _resetParsed() {
    context.read<DeliveryViewModel>().clearParsedOrder();
    setState(() => _isParsed = false);
  }

  Widget _buildTextInput() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Dán văn bản đơn hàng:',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.darkGrey,
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.lightGrey),
                borderRadius: BorderRadius.circular(8),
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
                  hintStyle: TextStyle(color: AppColors.grey, fontSize: 13),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.all(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildParsedPreview() {
    final viewModel = context.watch<DeliveryViewModel>();
    final order = viewModel.parsedOrder;

    if (order == null) {
      return const Center(child: Text('Không có dữ liệu'));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFD4E9FF), // Light blue box matching reference
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _BulletPoint(
              label: 'Khách Hàng',
              value: order.customerName,
            ),
            _BulletPoint(
              label: 'Liên hệ',
              value: order.phoneNumber,
              isPhone: true,
            ),
            _BulletPoint(
              label: 'Mẫu cúng',
              value: order.ceremonyType,
            ),
            if (order.packageName != null)
              _BulletPoint(
                label: 'Gói cúng',
                value: order.packageName!,
                isLink: true,
              ),
            _BulletPoint(
              label: 'Ngày Cúng',
              value: '${order.ceremonyDate.day}/${order.ceremonyDate.month}/${order.ceremonyDate.year}',
            ),
            if (order.ceremonyTime != null)
              _BulletPoint(
                label: 'Giờ Cúng',
                value: order.ceremonyTime!,
              ),
            _BulletPoint(
              label: 'Địa chỉ',
              value: order.ceremonyAddress,
            ),
            if (order.notes != null && order.notes!.isNotEmpty)
              _BulletPoint(
                label: 'Note',
                value: order.notes!,
                isNote: true,
              ),
            if (order.gifts != null && order.gifts!.isNotEmpty)
              _BulletPoint(
                label: 'Quà tặng',
                value: order.gifts!,
                isNote: true,
              ),
            _BulletPoint(
              label: 'Giá',
              value: _formatCurrency(order.totalPrice),
              isPrice: true,
            ),
            _BulletPoint(
              label: 'Tiền cọc',
              value: order.deposit > 0 ? _formatCurrency(order.deposit) : 'Không có',
              isDeposit: true,
            ),
          ],
        ),
      ),
    );
  }

  void _parseText() {
    final viewModel = context.read<DeliveryViewModel>();
    final success = viewModel.parseOrderText(_textController.text);

    if (success) {
      setState(() => _isParsed = true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(viewModel.parseError ?? 'Lỗi phân tích'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _saveOrder() async {
    final viewModel = context.read<DeliveryViewModel>();
    final success = await viewModel.saveParsedOrder();

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đơn hàng đã được lưu!'),
          backgroundColor: AppColors.success,
        ),
      );
      setState(() {
        _isParsed = false;
        _textController.clear();
      });
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không thể lưu đơn hàng, vui lòng thử lại'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  String _formatCurrency(int amount) {
    return amount.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
  }
}

/// Bullet point item matching reference design
class _BulletPoint extends StatelessWidget {
  final String label;
  final String value;
  final bool isPhone;
  final bool isLink;
  final bool isPrice;
  final bool isDeposit;
  final bool isNote;

  const _BulletPoint({
    required this.label,
    required this.value,
    this.isPhone = false,
    this.isLink = false,
    this.isPrice = false,
    this.isDeposit = false,
    this.isNote = false,
  });

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '• ',
            style: TextStyle(fontSize: 14, color: AppColors.black),
          ),
          Text(
            '$label: ',
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.black,
            ),
          ),
          Expanded(
            child: isPhone
                ? _PhoneText(text: value)
                : isPrice
                    ? Text(
                        value,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.success, // Green for price
                          fontWeight: FontWeight.w500,
                        ),
                      )
                    : isDeposit
                        ? Text(
                            value,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFFFF6B35), // Orange for deposit
                            ),
                          )
                        : isNote
                            ? Text(
                                value,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFFD32F2F), // Red for notes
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
                                        color: AppColors.blue,
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  )
                                : Text(
                                    value,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: AppColors.black,
                                    ),
                                  ),
          ),
        ],
      ),
    );
  }
}

/// Phone number text with blue color
class _PhoneText extends StatelessWidget {
  final String text;

  const _PhoneText({required this.text});

  @override
  Widget build(BuildContext context) {
    // Split phone numbers and make them blue
    final phones = text.split(' - ');

    return Wrap(
      children: List.generate(phones.length, (i) {
        return GestureDetector(
          onTap: () {
            PhoneLauncher.dial(phones[i]);
          },
          child: Text(
            phones[i],
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.blue,
              decoration: TextDecoration.underline,
            ),
          ),
        );
      }),
    );
  }
}
