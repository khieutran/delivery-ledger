import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../shared/formatters.dart';
import '../../data/contact_queue.dart';
import '../../data/courier_order.dart';
import '../../../../app/app_theme.dart';
import '../../../../shared/widgets/gradient_header.dart';
import '../../data/track_meter.dart';
import '../controllers/assigned_orders_controller.dart';
import '../controllers/run_controller.dart';
import '../widgets/delivery_card.dart';
import '../widgets/info_section.dart';
import '../widgets/order_actions.dart';
import '../widgets/order_status_badge.dart';
import '../widgets/run_actions.dart';
import '../../data/order_status.dart';
import '../../../catalog/data/catalog_models.dart';
import '../../../catalog/presentation/controllers/catalog_controller.dart';
import '../../../catalog/presentation/screens/package_screen.dart';
import '../../../catalog/presentation/screens/template_screen.dart';

class AssignedOrderDetailScreen extends StatefulWidget {
  const AssignedOrderDetailScreen({
    super.key,
    required this.order,
    this.queue,
    this.onDial,
    this.controller,
    this.runs,
    this.movable = false,
    this.onMoveUp,
    this.onMoveDown,
    this.onComplete,
    this.catalog,
  });
  final CourierOrder order;

  /// Tra cứu gói và mẫu (specs/013); không có thì gói, mẫu chỉ hiện tên, không bấm được.
  final CatalogController? catalog;

  /// Mở Ảnh báo cáo và Thanh toán khi đơn đã tới (Phase 6).
  final VoidCallback? onComplete;
  final ContactQueue? queue;

  /// Chạy đơn (Phase 5): Hủy xuất phát, Xem ảnh, Sửa km theo trạng thái.
  final RunController? runs;

  /// Đơn thuộc tuyến đang xem: có Đưa lên trước, Đưa xuống sau (cách thay cho kéo thả).
  final bool movable;

  /// Null thì nút tắt (đơn đã ở đầu hoặc cuối các đơn chưa tới).
  final VoidCallback? onMoveUp, onMoveDown;

  /// Có thì hiện nút Từ chối để trả đơn về quản lý.
  final AssignedOrdersController? controller;
  final Future<bool> Function(Uri)? onDial;
  @override
  State<AssignedOrderDetailScreen> createState() => _AssignedOrderDetailScreenState();
}

class _AssignedOrderDetailScreenState extends State<AssignedOrderDetailScreen> {
  String? _localStatus;
  int _localFailures = 0;

  /// Mở màn gói: đơn có bản chụp hàng chuẩn thì dùng bản chụp (kể cả gói đã ngưng); đơn cũ dùng
  /// gói đang bán trong danh mục; gói đã ngưng của đơn cũ thì null (không bấm được).
  VoidCallback? _packageOpener(CourierOrder order) {
    void push(Widget screen) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));
    final diff = order.itemDiff;
    if (diff != null) {
      return () => push(
        PackageScreen(
          name: diff.standardPackageName,
          priceVnd: diff.standardPriceVnd,
          fromOrder: true,
          items: [
            for (final item in diff.standardItems)
              PackageItemInfo(name: item.name, unit: item.unit, quantity: item.quantity, note: item.note),
          ],
        ),
      );
    }
    final pkg = order.packageId == null ? null : widget.catalog?.package(order.packageId!);
    if (pkg == null) return null;
    return () => push(PackageScreen(name: pkg.name, priceVnd: pkg.priceVnd, items: pkg.items));
  }

  /// Gọi khách rồi cập nhật trạng thái hiển thị theo kết quả vừa lưu.
  Future<void> _call([String? phone]) async {
    final chosen = await callAndRecord(
      context,
      order: widget.order,
      queue: widget.queue,
      phone: phone,
      onDial: widget.onDial,
    );
    if (chosen == null || !mounted) return;
    setState(() {
      if (chosen.result == 'REACHED') _localStatus = 'CONTACTED';
      if (chosen.result == 'NOT_REACHED') _localFailures++;
    });
  }

  Future<void> _reject() async {
    final controller = widget.controller;
    if (controller == null) return;
    final gone = await rejectOrder(context, controller: controller, order: widget.order);
    if (gone && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final runs = widget.runs;
    if (runs == null) return _build(context);
    return ListenableBuilder(listenable: runs, builder: (context, _) => _build(context));
  }

  Widget _build(BuildContext context) {
    final order = widget.order;
    final date = order.ceremonyDate;
    final pending = widget.queue?.pending.where((item) => item.orderId == order.id).toList() ?? [];
    final pendingFailures = pending.where((item) => item.result == 'NOT_REACHED').length;
    final failures = order.failedContactCount + (_localFailures > pendingFailures ? _localFailures : pendingFailures);
    final contactStatus =
        _localStatus ?? (pending.any((item) => item.result == 'REACHED') ? 'CONTACTED' : order.status);
    final status = widget.runs?.statusOf(order.id, contactStatus) ?? contactStatus;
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
                  if (widget.catalog != null && order.packageName.isNotEmpty)
                    ListenableBuilder(
                      listenable: widget.catalog!,
                      builder: (context, _) {
                        final open = _packageOpener(order);
                        return LinkRow(
                          key: const Key('order-package'),
                          label: 'Gói',
                          value: '${order.packageName} · ${Vnd.format(order.priceVnd)}',
                          action: 'Hàng chuẩn',
                          onTap: open,
                        );
                      },
                    )
                  else
                    InfoRow(icon: Icons.inventory_2_outlined, label: 'Gói', value: order.packageName),
                  if (widget.catalog != null && order.templateId != null && order.templateName.isNotEmpty)
                    LinkRow(
                      key: const Key('order-template'),
                      label: 'Mẫu bày trí',
                      value: order.templateName,
                      action: 'Xem ảnh, cách bày',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => TemplateScreen(
                            repository: widget.catalog!.repository,
                            templateId: order.templateId!,
                            title: order.templateName,
                          ),
                        ),
                      ),
                    )
                  else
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
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (order.itemDiff case final diff?)
                      Container(
                        key: const Key('items-diff-summary'),
                        margin: const EdgeInsets.only(bottom: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: AppPalette.primary.withValues(alpha: .07),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(diff.summary, style: const TextStyle(fontSize: 13.5, color: AppPalette.ink)),
                      ),
                    for (final (index, item) in order.items.indexed)
                      _ItemLine(
                        key: Key('order-item-$index'),
                        name: item['name']?.toString() ?? '',
                        amount: '${item['quantity'] ?? ''} ${item['unit'] ?? ''}'.trim(),
                        note: item['note']?.toString() ?? '',
                        tag: switch (item['change']) {
                          'ADDED' => const _Tag.added(),
                          'CHANGED' => _Tag.changed(
                            item['fromUnit'] != null && item['fromUnit'] != item['unit']
                                ? 'đổi từ ${item['fromQuantity']} ${item['fromUnit']}'
                                : 'đổi từ ${item['fromQuantity']}',
                          ),
                          _ => null,
                        },
                      ),
                    for (final (index, item) in (order.itemDiff?.removedItems ?? const <StandardItem>[]).indexed)
                      _ItemLine(
                        key: Key('order-item-removed-$index'),
                        name: item.name,
                        amount: '${item.quantity} ${item.unit}'.trim(),
                        note: item.note,
                        removed: true,
                        tag: const _Tag.removed(),
                      ),
                  ],
                ),
              ),
            ),
          ],
          if (widget.onComplete != null && status == 'ARRIVED') ...[
            const SizedBox(height: 12),
            _padded(
              FilledButton.icon(
                key: const Key('detail-complete'),
                onPressed: widget.onComplete,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                icon: const Icon(Icons.task_alt),
                label: const Text('Ảnh báo cáo và hoàn thành đơn'),
              ),
            ),
          ],
          if (widget.runs != null && (status == 'ON_THE_WAY' || isArrivedOrDone(status))) ...[
            const SizedBox(height: 12),
            _padded(SectionCard(title: 'Chạy đơn', child: _run(widget.runs!, status))),
          ],
          if (widget.movable && !isArrivedOrDone(status)) ...[
            const SizedBox(height: 12),
            _padded(
              SectionCard(
                title: 'Thứ tự giao',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      key: const Key('move-up'),
                      onPressed: widget.onMoveUp,
                      icon: const Icon(Icons.arrow_upward),
                      label: const Text('Đưa lên trước'),
                    ),
                    OutlinedButton.icon(
                      key: const Key('move-down'),
                      onPressed: widget.onMoveDown,
                      icon: const Icon(Icons.arrow_downward),
                      label: const Text('Đưa xuống sau'),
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
            child: Row(
              children: [
                if (widget.controller != null) ...[
                  OutlinedButton(
                    key: const Key('reject-order'),
                    onPressed: _reject,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: CourierColors.end,
                      side: const BorderSide(color: CourierColors.end),
                    ),
                    child: const Text('Từ chối'),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('call-customer'),
                    onPressed: order.phones.isEmpty ? null : () => _call(),
                    icon: const Icon(Icons.call),
                    label: const Text('Gọi khách'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Đang giao: Hủy xuất phát. Đã giao: giờ tới, km, Xem ảnh, Sửa km như Phase 5.
  Widget _run(RunController runs, String status) {
    final order = widget.order;
    final local = runs.localRun(order.id);
    final flows = RunFlows(controller: runs, onDirections: (_) async {});
    if (status == 'ON_THE_WAY') {
      final started = local?.startedAt ?? order.run?.startedAt;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(started == null ? 'Đang giao' : 'Đang giao · xuất phát ${vnClock(started)}'),
          const SizedBox(height: 8),
          OutlinedButton(
            key: Key('run-cancel-${order.id}'),
            onPressed: () => flows.cancel(context, order),
            style: OutlinedButton.styleFrom(
              foregroundColor: CourierColors.end,
              side: const BorderSide(color: CourierColors.end),
            ),
            child: const Text('Hủy xuất phát'),
          ),
        ],
      );
    }
    final arrived = local?.arrivedAt ?? order.run?.arrivedAt;
    final meters = local?.meters ?? order.run?.meters;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(arrived == null ? 'Đã giao' : 'Đã giao ${vnClock(arrived)} · ${formatKm(meters)}'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (local?.photoBase64 != null)
              OutlinedButton.icon(
                key: Key('run-photo-${order.id}'),
                onPressed: () => flows.showPhoto(context, local!.photoBase64!),
                icon: const Icon(Icons.image_outlined),
                label: const Text('Xem ảnh'),
              ),
            if (local != null && runs.canEditKm(order.id))
              OutlinedButton.icon(
                key: Key('run-edit-km-${order.id}'),
                onPressed: () => flows.editKm(context, order, local),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Sửa km'),
              ),
          ],
        ),
      ],
    );
  }

  Widget _padded(Widget child) => Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: child);

  /// Số điện thoại bấm được để gọi thẳng số đó.
  Widget _phone(String phone) {
    return InkWell(
      key: Key('order-phone-$phone'),
      onTap: () => _call(phone),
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
/// Nhãn nhỏ cạnh món: "thêm", "bớt", "đổi từ N" (bản mẫu specs/013).
class _Tag extends StatelessWidget {
  const _Tag.added() : text = 'thêm', background = const Color(0xFFE3F6E5), foreground = const Color(0xFF2E7D32);
  const _Tag.removed() : text = 'bớt', background = const Color(0xFFFDECEA), foreground = const Color(0xFFC62828);
  const _Tag.changed(this.text) : background = const Color(0xFFFFF3E0), foreground = const Color(0xFF8A5A12);

  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
    decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(6)),
    child: Text(
      text,
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: foreground),
    ),
  );
}

class _ItemLine extends StatelessWidget {
  const _ItemLine({
    super.key,
    required this.name,
    required this.amount,
    required this.note,
    this.tag,
    this.removed = false,
  });

  final String name;
  final String amount;
  final String note;
  final Widget? tag;

  /// Món bớt so với gói: gạch ngang tên và số lượng.
  final bool removed;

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
                Wrap(
                  spacing: 6,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: removed ? AppPalette.muted : AppPalette.ink,
                        decoration: removed ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    ?tag,
                  ],
                ),
                if (note.isNotEmpty) Text(note, style: const TextStyle(fontSize: 13, color: AppPalette.muted)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            amount,
            style: TextStyle(
              fontSize: 16,
              color: removed ? AppPalette.muted : AppPalette.ink,
              decoration: removed ? TextDecoration.lineThrough : null,
            ),
          ),
        ],
      ),
    );
  }
}
