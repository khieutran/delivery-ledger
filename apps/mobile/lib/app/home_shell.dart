import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../features/assigned_orders/data/contact_queue.dart';
import '../features/assigned_orders/presentation/controllers/assigned_orders_controller.dart';
import '../features/assigned_orders/presentation/controllers/run_controller.dart';
import '../features/assigned_orders/presentation/widgets/run_actions.dart';
import '../features/assigned_orders/presentation/screens/assigned_order_detail_screen.dart';
import '../features/assigned_orders/presentation/screens/assigned_orders_screen.dart';
import '../features/completion/presentation/controllers/completion_controller.dart';
import '../features/connection/presentation/screens/connection_check_screen.dart';
import '../features/shift/presentation/controllers/shift_controller.dart';
import '../features/shift/presentation/screens/shift_screen.dart';
import '../features/more/presentation/screens/more_page.dart';
import '../features/push/push_service.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.session,
    required this.orders,
    required this.contacts,
    this.push,
    this.healthCheck,
    this.runs,
    this.completion,
    this.shift,
  });
  final SessionController session;
  final AssignedOrdersController orders;
  final ContactQueue contacts;
  final PushService? push;
  final HealthCheck? healthCheck;

  /// Chạy đơn (Phase 5).
  final RunController? runs;

  /// Hoàn thành đơn (Phase 6).
  final CompletionController? completion;

  /// Ca làm (Phase 6).
  final ShiftController? shift;
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    final push = widget.push;
    if (push != null) {
      push.onRoute = _openRoute;
      push.onBanner = _showBanner;
      push.onReload = () => widget.orders.refresh(date: _selectedDate);
      push.start().then((_) => push.signedIn());
    }
  }

  void _showBanner(String text) {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    });
  }

  Future<void> _openRoute(String route) async {
    if (!mounted) return;
    if (route == 'orders' || route.startsWith('orders?date=')) {
      final date = route.startsWith('orders?date=') ? DateTime.tryParse(route.substring(12)) : null;
      setState(() {
        _index = 0;
        _selectedDate = date;
      });
      await widget.orders.refresh(date: date);
      return;
    }
    if (route.startsWith('order/')) {
      final id = route.substring(6);
      try {
        final order = await widget.orders.repository.detail(id);
        if (!mounted) return;
        setState(() => _index = 0);
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => AssignedOrderDetailScreen(order: order, queue: widget.contacts, controller: widget.orders),
          ),
        );
      } on Object {
        _showBanner('Không mở được đơn này. Vui lòng tải lại danh sách.');
      }
    }
  }

  Future<void> _logout() async {
    final runs = widget.runs;
    if (runs != null) {
      if (!await confirmLogoutWhileRunning(context, runs)) return;
      await runs.queue.sync();
      await runs.queue.clear();
      await runs.repository.clear();
    }
    await widget.push?.beforeLogout();
    await widget.orders.clear();
    await widget.contacts.clear();
    await widget.session.logout();
  }

  VoidCallback? get _openShift {
    final shift = widget.shift;
    if (shift == null) return null;
    return () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ShiftScreen(controller: shift)));
  }

  void _openConnectionCheck() => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => ConnectionCheckScreen(check: widget.healthCheck)));

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(
      index: _index,
      children: [
        AssignedOrdersScreen(
          controller: widget.orders,
          initialDate: _selectedDate,
          runs: widget.runs,
          completion: widget.completion,
          onOpenShift: _openShift,
        ),
        MorePage(
          controller: widget.session,
          onCheckConnection: _openConnectionCheck,
          onLogout: _logout,
          onOpenShift: _openShift,
        ),
      ],
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _index,
      onDestinationSelected: (index) => setState(() => _index = index),
      destinations: const [
        NavigationDestination(
          key: Key('tab-orders'),
          icon: Icon(Icons.two_wheeler_outlined),
          selectedIcon: Icon(Icons.two_wheeler),
          label: 'Giao Hàng',
        ),
        NavigationDestination(key: Key('tab-more'), icon: Icon(Icons.more_horiz), label: 'Khác'),
      ],
    ),
  );
}
