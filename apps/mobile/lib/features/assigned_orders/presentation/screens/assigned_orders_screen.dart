import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../shared/formatters.dart';
import '../../../../shared/widgets/state_view.dart';
import '../../data/courier_order.dart';
import '../controllers/assigned_orders_controller.dart';
import '../widgets/assigned_order_card.dart';
import '../widgets/order_actions.dart';
import '../widgets/orders_header.dart';
import 'assigned_order_detail_screen.dart';

/// Hai cách xem: đơn còn phải gọi khách, và toàn bộ đơn của một ngày.
enum _Section { pending, day }

/// Màn Giao Hàng: quản lý chia đơn trước một ngày, nhân viên gọi khách từ mục Chờ liên hệ
/// và xem lịch từng ngày ở mục Theo ngày.
class AssignedOrdersScreen extends StatefulWidget {
  const AssignedOrdersScreen({super.key, required this.controller, this.initialDate, this.today});

  final AssignedOrdersController controller;

  /// Mở từ thông báo của một ngày: vào thẳng mục Theo ngày của ngày đó.
  final DateTime? initialDate;

  /// Chỉ truyền trong test; mặc định là hôm nay của máy.
  final DateTime Function()? today;

  @override
  State<AssignedOrdersScreen> createState() => _AssignedOrdersScreenState();
}

class _AssignedOrdersScreenState extends State<AssignedOrdersScreen> with WidgetsBindingObserver {
  _Section _section = _Section.pending;
  late DateTime _day;

  AssignedOrdersController get _state => widget.controller;

  DateTime get _today {
    final now = (widget.today ?? DateTime.now)();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _openDay(widget.initialDate);
    _state.addListener(_changed);
    WidgetsBinding.instance.addPostFrameCallback((_) => _state.refresh(date: widget.initialDate));
  }

  /// Có ngày thì vào mục Theo ngày của ngày đó; không có thì mục Theo ngày mặc định là ngày mai.
  void _openDay(DateTime? date) {
    if (date == null) {
      _day = _today.add(const Duration(days: 1));
      return;
    }
    _day = DateTime(date.year, date.month, date.day);
    _section = _Section.day;
  }

  @override
  void didUpdateWidget(covariant AssignedOrdersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
      widget.controller.refresh();
    }
    if (oldWidget.initialDate != widget.initialDate && widget.initialDate != null) {
      setState(() => _openDay(widget.initialDate));
      _state.refresh(date: widget.initialDate);
    }
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _state.refresh(date: _section == _Section.day ? _day : null);
  }

  @override
  void dispose() {
    _state.removeListener(_changed);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Đơn đã có kết quả "Đã gọi được" đang chờ gửi thì coi như đã liên hệ.
  String _statusOf(CourierOrder order) {
    final reached = _state.queue?.pending.any((item) => item.orderId == order.id && item.result == 'REACHED') ?? false;
    return reached ? 'CONTACTED' : order.status;
  }

  int _byTime(CourierOrder a, CourierOrder b) {
    final day = a.ceremonyDate.compareTo(b.ceremonyDate);
    if (day != 0) return day;
    final aTime = a.ceremonyTime.isEmpty ? '99:99' : a.ceremonyTime;
    final bTime = b.ceremonyTime.isEmpty ? '99:99' : b.ceremonyTime;
    return aTime.compareTo(bTime);
  }

  bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: _today.subtract(const Duration(days: 30)),
      lastDate: _today.add(const Duration(days: 60)),
      helpText: 'Xem đơn ngày',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _day = picked;
      _section = _Section.day;
    });
    _state.refresh(date: picked);
  }

  Future<void> _open(CourierOrder order) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => AssignedOrderDetailScreen(order: order, queue: _state.queue, controller: _state),
      ),
    );
    if (mounted) _state.refresh(date: _section == _Section.day ? _day : null);
  }

  Future<void> _call(CourierOrder order) async {
    final chosen = await callAndRecord(context, order: order, queue: _state.queue);
    if (chosen != null && mounted) setState(() {});
  }

  Future<void> _reject(CourierOrder order) => rejectOrder(context, controller: _state, order: order);

  @override
  Widget build(BuildContext context) {
    final orders = [..._state.orders]..sort(_byTime);
    final waiting = orders.where((order) => _statusOf(order) == 'ASSIGNED').toList();
    final contacted = orders.length - waiting.length;
    final notReached = waiting.where((order) => order.failedContactCount > 0).length;
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OrdersHeader(
            date: _day,
            assigned: waiting.length,
            contacted: contacted,
            notReached: notReached,
            onPickDate: _pickDate,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 4, 4),
            child: Row(
              children: [
                Expanded(
                  child: SegmentedButton<_Section>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: _Section.pending,
                        label: Text('Chờ liên hệ (${waiting.length})', key: const Key('segment-pending')),
                      ),
                      const ButtonSegment(
                        value: _Section.day,
                        label: Text('Theo ngày', key: Key('segment-day')),
                      ),
                    ],
                    selected: {_section},
                    onSelectionChanged: (value) => setState(() => _section = value.first),
                  ),
                ),
                IconButton(
                  tooltip: 'Làm mới đơn',
                  icon: const Icon(Icons.refresh),
                  onPressed: () => _state.refresh(date: _section == _Section.day ? _day : null),
                ),
              ],
            ),
          ),
          if (_state.isCached && _state.fetchedAt != null)
            _Notice(icon: Icons.cloud_off_outlined, text: 'Đang xem dữ liệu lúc ${_cacheTime(_state.fetchedAt!)}'),
          for (final id in _state.rejectedOrders)
            _Notice(
              icon: Icons.info_outline,
              text: 'Đơn $id không còn thuộc về bạn hoặc đã hủy; kết quả chờ gửi đã được bỏ.',
            ),
          Expanded(child: _body(_section == _Section.pending ? waiting : _dayOrders(orders))),
        ],
      ),
    );
  }

  List<CourierOrder> _dayOrders(List<CourierOrder> orders) =>
      orders.where((order) => _sameDay(order.ceremonyDate, _day)).toList();

  Widget _body(List<CourierOrder> shown) {
    if (_state.loading && _state.orders.isEmpty) return const StateView.loading();
    if (_state.error != null && _state.orders.isEmpty) {
      return StateView.error(message: 'Không tải được đơn. Kiểm tra kết nối rồi thử lại.', onRetry: _state.refresh);
    }
    final pending = _section == _Section.pending;
    return RefreshIndicator(
      onRefresh: () => _state.refresh(date: pending ? null : _day),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        children: [
          if (!pending)
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 10, 2, 8),
              child: Text(
                '${formatDate(_day)} · ${LunarDate.fromSolar(_day).label}',
                style: brandSerif(fontSize: 24, color: AppPalette.ink),
              ),
            ),
          if (shown.isEmpty)
            SizedBox(
              height: MediaQuery.sizeOf(context).height * .4,
              child: StateView.empty(
                icon: pending ? Icons.task_alt : Icons.event_available_outlined,
                title: pending ? 'Không còn đơn chờ liên hệ' : 'Không có đơn ngày này',
                message: pending ? 'Đơn mới được chia sẽ hiện ở đây.' : 'Chọn ngày khác ở góc trên.',
                actionLabel: 'Thử lại',
                onAction: () => _state.refresh(date: pending ? null : _day),
              ),
            ),
          for (final order in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AssignedOrderCard(
                order: order,
                pending: _state.queue?.hasPending(order.id) ?? false,
                pendingContacts: _state.queue?.pending.where((item) => item.orderId == order.id).toList() ?? [],
                showDate: pending,
                onTap: () => _open(order),
                onCall: pending ? () => _call(order) : null,
                onReject: pending ? () => _reject(order) : null,
              ),
            ),
        ],
      ),
    );
  }

  String _cacheTime(DateTime utc) {
    final local = utc.toUtc().add(const Duration(hours: 7));
    return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')} '
        '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}';
  }
}

/// Dòng báo nhỏ dưới tiêu đề: đang xem dữ liệu cũ, đơn bị lấy lại.
class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppPalette.noticeSurface, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppPalette.noticeText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: const TextStyle(color: AppPalette.noticeText, fontSize: 14)),
          ),
        ],
      ),
    );
  }
}
