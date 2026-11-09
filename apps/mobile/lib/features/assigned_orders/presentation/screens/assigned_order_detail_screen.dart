import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../shared/formatters.dart';
import '../../data/contact_queue.dart';
import '../../data/courier_order.dart';
import '../../../../app/app_theme.dart';
import '../../../../shared/widgets/gradient_header.dart';
import '../widgets/contact_result_dialog.dart';
import '../widgets/info_section.dart';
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

  /// Nút Gọi khách: một số thì gọi luôn, nhiều số thì cho chọn.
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
    await _dial(phone);
  }

  /// Mở trình gọi điện rồi hỏi kết quả liên hệ.
  Future<void> _dial(String phone) async {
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
    final status = _localStatus ?? (pending.any((item) => item.result == 'REACHED') ? 'CONTACTED' : order.status);
    final place = [order.address, order.district].where((part) => part.isNotEmpty).join(', ');
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          GradientHeader(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  tooltip: 'Quay lại',
                  color: Colors.white,
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.pop(context),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(order.customerName, style: brandSerif(fontSize: 34, color: Colors.white, height: 1.15)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 10,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          OrderStatusBadge(status: status, onDark: true),
                          Text(
                            '${order.code} · ${formatDate(date)} · ${LunarDate.fromSolar(date).label}',
                            style: const TextStyle(color: Colors.white, fontSize: 15),
                          ),
                          if (pending.isNotEmpty)
                            const Text(
                              'Chưa đồng bộ',
                              style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _padded(
            SectionCard(
              title: 'Thông tin đơn',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final phone in order.phones) _phone(phone),
                  InfoRow(icon: Icons.place_outlined, label: 'Địa chỉ', value: place),
                  InfoRow(icon: Icons.inventory_2_outlined, label: 'Gói', value: order.packageName),
                  InfoRow(icon: Icons.table_restaurant_outlined, label: 'Mẫu', value: order.templateName),
                  InfoRow(icon: Icons.schedule, label: 'Giờ có mặt', value: order.ceremonyTime),
                  if (order.depositVnd > 0)
                    InfoRow(
                      icon: Icons.savings_outlined,
                      label: 'Đã cọc',
                      value: Vnd.format(order.depositVnd),
                      valueColor: CourierColors.deposit,
                    ),
                  InfoRow(icon: Icons.card_giftcard_outlined, label: 'Quà', value: _gifts(order.gifts)),
                  if (order.note.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: CourierColors.noteSurface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        order.note,
                        style: const TextStyle(color: CourierColors.note, fontSize: 15, height: 1.35),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (order.items.isNotEmpty) ...[
            const SizedBox(height: 12),
            _padded(
              SectionCard(
                title: 'Hàng hóa',
                child: Column(
                  children: [
                    for (final item in order.items)
                      _ItemLine(
                        name: item['name']?.toString() ?? '',
                        amount: '${item['quantity'] ?? ''} ${item['unit'] ?? ''}'.trim(),
                        note: item['note']?.toString() ?? '',
                      ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          _padded(
            SectionCard(
              title: 'Liên hệ khách',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (failures > 0)
                    InfoRow(
                      icon: Icons.phone_missed_outlined,
                      label: 'Chưa gọi được',
                      value: '$failures lần',
                      valueColor: CourierColors.note,
                    ),
                  if (order.contacts.isEmpty && pending.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Text('Chưa có lần liên hệ nào.', style: TextStyle(color: AppPalette.muted)),
                    ),
                  for (final contact in order.contacts)
                    InfoRow(
                      icon: contact['result'] == 'REACHED' ? Icons.call_made : Icons.phone_missed_outlined,
                      label:
                          '${contact['result'] == 'REACHED' ? 'Đã gọi được' : 'Chưa gọi được'} · '
                          '${contact['phone'] ?? ''} · ${_time(contact['recordedAt'])}',
                      value: (contact['note'] ?? '').toString().isEmpty ? '—' : contact['note'].toString(),
                    ),
                  for (final item in pending)
                    InfoRow(
                      icon: Icons.cloud_off_outlined,
                      label:
                          '${item.result == 'REACHED' ? 'Đã gọi được' : 'Chưa gọi được'} · ${item.phone} · '
                          'Chưa đồng bộ',
                      value: item.note.isEmpty ? '—' : item.note,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      // Nút gọi luôn nằm dưới đáy, bấm được bằng một tay mà không phải cuộn.
      bottomNavigationBar: ColoredBox(
        color: AppPalette.surface,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: FilledButton.icon(
              key: const Key('call-customer'),
              onPressed: order.phones.isEmpty ? null : _call,
              icon: const Icon(Icons.call),
              label: const Text('Gọi khách'),
            ),
          ),
        ),
      ),
    );
  }

  Widget _padded(Widget child) => Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: child);

  /// Số điện thoại bấm được để gọi thẳng số đó.
  Widget _phone(String phone) {
    return InkWell(
      key: Key('order-phone-$phone'),
      onTap: () => _dial(phone),
      borderRadius: BorderRadius.circular(10),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            const Icon(Icons.phone_outlined, size: 20, color: AppPalette.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                phone,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AppPalette.primary),
              ),
            ),
            const Text(
              'Gọi',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppPalette.primary),
            ),
          ],
        ),
      ),
    );
  }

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

/// Một dòng hàng hóa: tên, số lượng, ghi chú.
class _ItemLine extends StatelessWidget {
  const _ItemLine({required this.name, required this.amount, required this.note});

  final String name;
  final String amount;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: CourierColors.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppPalette.ink),
                ),
                if (note.isNotEmpty) Text(note, style: const TextStyle(fontSize: 13, color: AppPalette.muted)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(amount, style: const TextStyle(fontSize: 16, color: AppPalette.ink)),
        ],
      ),
    );
  }
}
