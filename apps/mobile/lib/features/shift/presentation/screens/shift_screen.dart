import 'dart:async';

import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../data/shift_repository.dart';
import '../controllers/shift_controller.dart';

/// Ca làm: đơn hoàn thành chưa chốt, tiền mặt đã nhận, tiền công, tiền phải nộp; chốt ca (specs/011 US3).
class ShiftScreen extends StatefulWidget {
  const ShiftScreen({super.key, required this.controller});

  final ShiftController controller;

  @override
  State<ShiftScreen> createState() => _ShiftScreenState();
}

class _ShiftScreenState extends State<ShiftScreen> {
  ShiftController get _shift => widget.controller;

  @override
  void initState() {
    super.initState();
    unawaited(_shift.load());
  }

  static String _when(DateTime time) {
    final vn = time.toUtc().add(const Duration(hours: 7));
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(vn.hour)}:${two(vn.minute)} ${two(vn.day)}/${two(vn.month)}/${vn.year}';
  }

  Future<void> _close(OpenShift open) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Chốt ca với ${open.orders.length} đơn?'),
        content: const Text('Sau khi chốt, số tiền của các đơn trong ca được khóa để quản lý đối soát.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Quay lại')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Chốt ca')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final shift = await _shift.close();
    if (shift == null) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          shift.dueVnd >= 0
              ? 'Đã chốt ca: phải nộp ${Vnd.format(shift.dueVnd)}'
              : 'Đã chốt ca: công ty trả bạn ${Vnd.format(-shift.dueVnd)}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ca làm')),
      body: ListenableBuilder(
        listenable: _shift,
        builder: (context, _) {
          final open = _shift.open;
          final reason = _shift.blockedReason;
          final unsent = _shift.pendingCompletions();
          return RefreshIndicator(
            onRefresh: _shift.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                if (_shift.loading && open == null) const Center(child: CircularProgressIndicator()),
                if (open != null) ...[
                  _totals(open),
                  const SizedBox(height: 16),
                  const Text(
                    'Đơn hoàn thành chưa chốt',
                    style: TextStyle(color: AppPalette.ink, fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  for (final order in open.orders) _orderRow(order),
                  for (final code in unsent)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.cloud_off_outlined),
                      title: Text('$code · Chưa gửi, công tính sau khi gửi'),
                    ),
                  if (open.orders.isEmpty && unsent.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text('Chưa có đơn hoàn thành nào chưa chốt.', style: TextStyle(color: AppPalette.muted)),
                    ),
                ],
                if (_shift.error != null && open != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(_shift.error!, style: const TextStyle(color: AppPalette.errorText)),
                  ),
                const SizedBox(height: 16),
                if (reason != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(reason, style: const TextStyle(color: AppPalette.muted, fontSize: 15)),
                  ),
                FilledButton(
                  key: const Key('shift-close'),
                  onPressed: reason == null && !_shift.closing ? () => _close(open!) : null,
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  child: Text(_shift.closing ? 'Đang chốt ca…' : 'Chốt ca'),
                ),
                if (_shift.history.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  const Text(
                    'Ca đã chốt',
                    style: TextStyle(color: AppPalette.ink, fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  for (final shift in _shift.history) _historyRow(shift),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _totals(OpenShift open) {
    Widget box(Key key, String label, int amount, {bool strong = false}) => Container(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: strong ? AppPalette.primary : AppPalette.paperEdge,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: strong ? Colors.white : AppPalette.muted, fontSize: 15),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                Vnd.format(amount),
                style: TextStyle(
                  color: strong ? Colors.white : AppPalette.ink,
                  fontSize: strong ? 22 : 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
    final owesCompany = open.dueVnd >= 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        box(const Key('shift-cash'), 'Tiền mặt đã nhận', open.cashVnd),
        const SizedBox(height: 8),
        box(const Key('shift-wage'), 'Tiền công', open.wageVnd),
        const SizedBox(height: 8),
        box(
          const Key('shift-due'),
          owesCompany ? 'Tiền phải nộp' : 'Công ty trả bạn',
          owesCompany ? open.dueVnd : -open.dueVnd,
          strong: true,
        ),
      ],
    );
  }

  static const _methods = {'CASH': 'Tiền mặt', 'TRANSFER': 'Chuyển khoản', 'NONE': 'Không thu thêm'};

  Widget _orderRow(ShiftOrder order) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text('${order.code} · ${order.customerName}'),
    subtitle: Text(
      '${_methods[order.method] ?? order.method}'
      '${order.method == 'CASH' ? ' ${Vnd.format(order.cashVnd)}' : ''} · công ${Vnd.format(order.wageVnd)}',
    ),
  );

  Widget _historyRow(ClosedShift shift) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text('${_when(shift.closedAt)} · ${shift.orderCount} đơn'),
    subtitle: Text(
      'Tiền mặt ${Vnd.format(shift.cashVnd)} · công ${Vnd.format(shift.wageVnd)} · '
      '${shift.dueVnd >= 0 ? 'nộp ${Vnd.format(shift.dueVnd)}' : 'công ty trả ${Vnd.format(-shift.dueVnd)}'}',
    ),
    trailing: Text(
      shift.reconciled ? 'Đã đối soát' : 'Chờ đối soát',
      style: TextStyle(color: shift.reconciled ? const Color(0xFF1F6B4F) : AppPalette.noticeText, fontWeight: FontWeight.w600),
    ),
  );
}
