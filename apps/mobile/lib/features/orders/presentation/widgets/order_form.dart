import 'package:flutter/material.dart';

import '../../../../data/local/database_service.dart';
import '../../../../data/models/order_model.dart';
import '../../../../shared/formatters.dart';

/// Giữ dữ liệu của form đơn, dùng cho nhập tay và sửa đơn.
class OrderFormController {
  OrderFormController({OrderModel? order})
    : name = TextEditingController(text: order?.snapshotCustomerName ?? ''),
      phone = TextEditingController(text: order?.snapshotPhoneNumber ?? ''),
      address = TextEditingController(text: order?.ceremonyAddress ?? ''),
      package = TextEditingController(text: order?.snapshotTemplateName ?? ''),
      time = TextEditingController(text: order?.ceremonyTime ?? ''),
      note = TextEditingController(text: order?.importantNote ?? ''),
      deposit = TextEditingController(text: order == null ? '' : '${order.deposit}'),
      total = TextEditingController(text: order == null ? '' : '${order.totalPrice}'),
      date = order?.ceremonyDate ?? DateTime.now();

  final TextEditingController name;
  final TextEditingController phone;
  final TextEditingController address;
  final TextEditingController package;
  final TextEditingController time;
  final TextEditingController note;
  final TextEditingController deposit;
  final TextEditingController total;
  final formKey = GlobalKey<FormState>();
  DateTime date;

  List<TextEditingController> get fields => [name, phone, address, package, time, note, deposit, total];

  bool get hasContent => fields.any((field) => field.text.isNotEmpty);

  bool validate() => formKey.currentState?.validate() ?? false;

  static int _money(TextEditingController field) {
    return int.tryParse(field.text.replaceAll(RegExp(r'[^\d]'), '')) ?? 0;
  }

  OrderModel toNewOrder() {
    return OrderModel(
      id: DatabaseService.generateId(),
      customerId: DatabaseService.generateId(),
      snapshotTemplateName: package.text.trim(),
      ceremonyDate: date,
      ceremonyTime: time.text.trim(),
      ceremonyAddress: address.text.trim(),
      importantNote: note.text.trim(),
      deposit: _money(deposit),
      totalPrice: _money(total),
      snapshotCustomerName: name.text.trim(),
      snapshotPhoneNumber: phone.text.trim(),
    );
  }

  OrderModel applyTo(OrderModel order, {required String status}) {
    return order.copyWith(
      snapshotCustomerName: name.text.trim(),
      snapshotPhoneNumber: phone.text.trim(),
      ceremonyDate: date,
      ceremonyTime: time.text.trim(),
      ceremonyAddress: address.text.trim(),
      snapshotTemplateName: package.text.trim(),
      importantNote: note.text.trim(),
      deposit: _money(deposit),
      totalPrice: _money(total),
      status: status,
    );
  }

  void dispose() {
    for (final field in fields) {
      field.dispose();
    }
  }
}

class OrderForm extends StatefulWidget {
  const OrderForm({super.key, required this.controller});

  final OrderFormController controller;

  @override
  State<OrderForm> createState() => _OrderFormState();
}

class _OrderFormState extends State<OrderForm> {
  OrderFormController get _form => widget.controller;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _form.date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _form.date = picked);
  }

  static String? Function(String?) _required(String message) {
    return (value) => (value == null || value.trim().isEmpty) ? message : null;
  }

  Widget _field({
    required Key key,
    required TextEditingController controller,
    required String label,
    String? Function(String?)? validator,
    TextInputType? keyboard,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        key: key,
        controller: controller,
        validator: validator,
        keyboardType: keyboard,
        maxLines: maxLines,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _field(
            key: const Key('form-name'),
            controller: _form.name,
            label: 'Tên khách hàng',
            validator: _required('Vui lòng nhập tên khách'),
          ),
          _field(
            key: const Key('form-phone'),
            controller: _form.phone,
            label: 'Số điện thoại',
            keyboard: TextInputType.phone,
          ),
          _field(
            key: const Key('form-address'),
            controller: _form.address,
            label: 'Địa chỉ',
            validator: _required('Vui lòng nhập địa chỉ'),
            maxLines: 2,
          ),
          _field(
            key: const Key('form-package'),
            controller: _form.package,
            label: 'Gói',
            validator: _required('Vui lòng nhập gói'),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: OutlinedButton.icon(
              key: const Key('form-date'),
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today_outlined, size: 18),
              label: Text('Ngày: ${formatDate(_form.date)}'),
            ),
          ),
          _field(key: const Key('form-time'), controller: _form.time, label: 'Giờ có mặt'),
          _field(
            key: const Key('form-total'),
            controller: _form.total,
            label: 'Giá',
            keyboard: TextInputType.number,
            validator: _required('Vui lòng nhập giá'),
          ),
          _field(
            key: const Key('form-deposit'),
            controller: _form.deposit,
            label: 'Tiền cọc',
            keyboard: TextInputType.number,
          ),
          _field(key: const Key('form-note'), controller: _form.note, label: 'Ghi chú', maxLines: 3),
        ],
      ),
    );
  }
}
