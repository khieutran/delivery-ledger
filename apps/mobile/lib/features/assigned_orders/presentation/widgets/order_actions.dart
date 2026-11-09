import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/contact_queue.dart';
import '../../data/courier_order.dart';
import '../../data/courier_orders_repository.dart';
import '../controllers/assigned_orders_controller.dart';
import 'contact_result_dialog.dart';
import 'reject_dialog.dart';

typedef Dialer = Future<bool> Function(Uri uri);

void _say(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

/// Gọi khách rồi ghi kết quả. [phone] null: một số thì gọi luôn, nhiều số thì cho chọn.
/// Trả kết quả đã lưu, null khi không gọi hoặc không lưu.
Future<ContactResult?> callAndRecord(
  BuildContext context, {
  required CourierOrder order,
  required ContactQueue? queue,
  String? phone,
  Dialer? onDial,
  void Function(String phone)? onDialed,
}) async {
  if (order.phones.isEmpty) return null;
  var number = phone ?? (order.phones.length == 1 ? order.phones.first : null);
  number ??= await showModalBottomSheet<String>(
    context: context,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          const ListTile(title: Text('Chọn số điện thoại')),
          for (final value in order.phones)
            ListTile(
              leading: const Icon(Icons.call_outlined),
              title: Text(value),
              onTap: () => Navigator.pop(context, value),
            ),
        ],
      ),
    ),
  );
  if (number == null || !context.mounted) return null;
  try {
    final opened = await (onDial ?? launchUrl)(Uri(scheme: 'tel', path: number));
    if (!opened) {
      if (context.mounted) _say(context, 'Không mở được trình gọi điện.');
      return null;
    }
    onDialed?.call(number);
  } on Exception {
    if (context.mounted) _say(context, 'Không mở được trình gọi điện.');
    return null;
  }
  if (!context.mounted) return null;
  final chosen = await showContactResultDialog(context);
  if (chosen == null || queue == null) return null;
  final rejected = await queue.record(orderId: order.id, result: chosen.result, phone: number, note: chosen.note);
  if (!context.mounted) return chosen;
  if (rejected.isNotEmpty) {
    _say(context, 'Đơn không còn thuộc về bạn hoặc đã hủy; kết quả liên hệ không được lưu.');
    return null;
  }
  _say(context, queue.hasPending(order.id) ? 'Đã lưu trên máy, chưa đồng bộ.' : 'Đã lưu kết quả liên hệ.');
  return chosen;
}

/// Hỏi lý do rồi trả đơn về quản lý. Trả true khi đơn đã rời khỏi tay mình.
Future<bool> rejectOrder(
  BuildContext context, {
  required AssignedOrdersController controller,
  required CourierOrder order,
  String initialReason = '',
}) async {
  final reason = await showRejectDialog(context, orderCode: order.code, initialReason: initialReason);
  if (reason == null || !context.mounted) return false;
  final outcome = await controller.reject(order.id, reason);
  if (!context.mounted) return outcome != RejectOutcome.offline;
  switch (outcome) {
    case RejectOutcome.done:
      _say(context, 'Đã trả đơn ${order.code} về quản lý.');
      return true;
    case RejectOutcome.gone:
      _say(context, 'Đơn ${order.code} không còn thuộc về bạn hoặc đã hủy.');
      return true;
    case RejectOutcome.offline:
      _say(context, 'Cần có mạng để trả đơn. Thử lại khi có mạng.');
      return false;
  }
}
