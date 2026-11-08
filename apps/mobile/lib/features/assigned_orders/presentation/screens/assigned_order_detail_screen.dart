import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../shared/formatters.dart';
import '../../data/contact_queue.dart';
import '../../data/courier_order.dart';
import '../widgets/contact_result_dialog.dart';
import '../widgets/order_status_badge.dart';

class AssignedOrderDetailScreen extends StatefulWidget {
  const AssignedOrderDetailScreen({super.key, required this.order, this.queue, this.onDial});
  final CourierOrder order;
  final ContactQueue? queue;
  final Future<bool> Function(Uri)? onDial;
  @override
  State<AssignedOrderDetailScreen> createState() => _AssignedOrderDetailScreenState();
}

class _AssignedOrderDetailScreenState extends State<AssignedOrderDetailScreen> {
  String? _localStatus;
  int _localFailures = 0;

  Future<void> _call() async {
    if (widget.order.phones.isEmpty) return;
    String? phone;
    if (widget.order.phones.length == 1) {
      phone = widget.order.phones.first;
    } else {
      phone = await showModalBottomSheet<String>(
        context: context,
        builder: (context) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const ListTile(title: Text('Chọn số điện thoại')),
              for (final value in widget.order.phones)
                ListTile(
                  leading: const Icon(Icons.call_outlined),
                  title: Text(value),
                  onTap: () => Navigator.pop(context, value),
                ),
            ],
          ),
        ),
      );
    }
    if (phone == null || !mounted) return;
    try {
      final opened = await (widget.onDial ?? launchUrl)(Uri(scheme: 'tel', path: phone));
      if (!opened) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Không mở được trình gọi điện.')));
        }
        return;
      }
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Không mở được trình gọi điện.')));
      }
      return;
    }
    if (!mounted) return;
    await _record(phone);
  }

  Future<void> _record(String phone) async {
    final chosen = await showContactResultDialog(context);
    if (chosen == null || widget.queue == null) return;
    final rejected = await widget.queue!.record(
      orderId: widget.order.id,
      result: chosen.result,
      phone: phone,
      note: chosen.note,
    );
    if (!mounted) return;
    if (rejected.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đơn không còn thuộc về bạn hoặc đã hủy; kết quả liên hệ không được lưu.')),
      );
      return;
    }
    setState(() {
      if (chosen.result == 'REACHED') _localStatus = 'CONTACTED';
      if (chosen.result == 'NOT_REACHED') _localFailures++;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.queue!.hasPending(widget.order.id) ? 'Đã lưu trên máy, chưa đồng bộ.' : 'Đã lưu kết quả liên hệ.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final date = order.ceremonyDate;
    final pending = widget.queue?.pending.where((item) => item.orderId == order.id).toList() ?? [];
    final pendingFailures = pending.where((item) => item.result == 'NOT_REACHED').length;
    final failures = order.failedContactCount + (_localFailures > pendingFailures ? _localFailures : pendingFailures);
    return Scaffold(
      appBar: AppBar(
        title: Text('Đơn ${order.code}'),
        leading: IconButton(
          tooltip: 'Quay lại',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OrderStatusBadge(
                status: _localStatus ?? (pending.any((item) => item.result == 'REACHED') ? 'CONTACTED' : order.status),
              ),
              if (pending.isNotEmpty) const Chip(label: Text('Chưa đồng bộ')),
            ],
          ),
          const SizedBox(height: 12),
          _field('Khách hàng', order.customerName),
          _field('Số điện thoại', order.phones.join(' · ')),
          _field('Địa chỉ', order.address),
          _field('Quận/huyện', order.district),
          _field('Ngày dương', formatDate(date)),
          _field('Ngày âm', LunarDate.fromSolar(date).label),
          _field('Giờ', order.ceremonyTime),
          _field('Gói', order.packageName),
          _field('Mẫu', order.templateName),
          if (order.items.isNotEmpty) _section('Hàng hóa'),
          for (final item in order.items)
            _field(
              item['name']?.toString() ?? 'Hàng hóa',
              '${item['quantity'] ?? ''} ${item['unit'] ?? ''}${_note(item['note'])}',
            ),
          _field('Tiền cọc', Vnd.format(order.depositVnd)),
          _field('Quà', _gifts(order.gifts)),
          _field('Ghi chú', order.note),
          if (failures > 0) _field('Chưa gọi được', '$failures lần'),
          _section('Lịch sử liên hệ'),
          if (order.contacts.isEmpty) const Text('Chưa có lần liên hệ nào.'),
          for (final contact in order.contacts)
            _field(
              contact['result'] == 'REACHED' ? 'Đã gọi được' : 'Chưa gọi được',
              '${contact['phone'] ?? ''} · ${_time(contact['recordedAt'])}${_note(contact['note'])}',
            ),
        ],
      ),
      // Nút gọi luôn nằm dưới đáy, bấm được bằng một tay mà không phải cuộn.
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: FilledButton.icon(
          key: const Key('call-customer'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: order.phones.isEmpty ? null : _call,
          icon: const Icon(Icons.call),
          label: const Text('Gọi khách'),
        ),
      ),
    );
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 8),
    child: Text(title, style: Theme.of(context).textTheme.titleMedium),
  );
  Widget _field(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 3),
        Text(value.isEmpty ? '—' : value),
      ],
    ),
  );
  String _note(dynamic value) => value == null || value.toString().isEmpty ? '' : ' · $value';
  String _gifts(dynamic value) => value is List
      ? value.map((gift) => gift is Map ? (gift['name'] ?? '').toString() : gift.toString()).join(', ')
      : value?.toString() ?? '';
  String _time(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return '';
    final local = date.toUtc().add(const Duration(hours: 7));
    return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')} ${formatDate(local)}';
  }
}
