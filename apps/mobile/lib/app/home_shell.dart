import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../features/announcements/presentation/controllers/announcements_controller.dart';
import '../features/announcements/presentation/screens/announcement_screen.dart';
import '../features/assigned_orders/data/contact_queue.dart';
import '../features/assigned_orders/presentation/controllers/assigned_orders_controller.dart';
import '../features/assigned_orders/presentation/controllers/run_controller.dart';
import '../features/assigned_orders/presentation/screens/assigned_order_detail_screen.dart';
import '../features/assigned_orders/presentation/screens/assigned_orders_screen.dart';
import '../features/assigned_orders/presentation/widgets/run_actions.dart';
import '../features/catalog/presentation/controllers/catalog_controller.dart';
import '../features/completion/presentation/controllers/completion_controller.dart';
import '../features/connection/presentation/screens/connection_check_screen.dart';
import '../features/income/data/income_models.dart';
import '../features/income/presentation/controllers/income_controller.dart';
import '../features/income/presentation/screens/income_screen.dart';
import '../features/more/presentation/screens/more_page.dart';
import '../features/push/push_service.dart';
import '../features/schedule/presentation/controllers/schedule_controller.dart';
import '../features/schedule/presentation/screens/schedule_screen.dart';
import '../features/shift/presentation/controllers/shift_controller.dart';
import 'app_theme.dart';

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
    this.income,
    this.catalog,
    this.announcements,
    this.schedule,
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

  /// Tab Thu nhập (Phase 012); không có thì thanh đáy chỉ còn Giao Hàng và Khác.
  final IncomeController? income;

  /// Tra cứu gói, mẫu bày trí (specs/013).
  final CatalogController? catalog;

  /// Thông báo công ty (specs/013 US3): số chưa đọc trên tab Khác, mở từ thông báo đẩy.
  final AnnouncementsController? announcements;

  /// Lịch làm việc (specs/014).
  final ScheduleController? schedule;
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
      push.onReload = () {
        widget.orders.refresh(date: _selectedDate);
        widget.announcements?.load();
      };
      push.start().then((_) => push.signedIn());
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.announcements?.load();
      widget.catalog?.load();
    });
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
    final announcements = widget.announcements;
    if (route.startsWith('announcement/') && announcements != null) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AnnouncementScreen(controller: announcements, id: route.substring(13)),
        ),
      );
      return;
    }
    final schedule = widget.schedule;
    if (route.startsWith('schedule?week=') && schedule != null) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ScheduleScreen(controller: schedule, initialWeek: route.substring(14)),
        ),
      );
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
            builder: (_) => AssignedOrderDetailScreen(
              order: order,
              queue: widget.contacts,
              controller: widget.orders,
              catalog: widget.catalog,
            ),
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
    await widget.income?.cache.clear();
    await widget.announcements?.clear();
    await widget.catalog?.repository.cache.clear();
    await widget.schedule?.clear();
    await widget.session.logout();
  }

  void _openConnectionCheck() => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => ConnectionCheckScreen(check: widget.healthCheck)));

  /// Chọn tab đáy; mở tab Thu nhập thì tải lại số liệu.
  void _select(int index) {
    setState(() => _index = index);
    final income = widget.income;
    if (income != null && index == 1) {
      income.refresh();
      widget.shift?.load();
    }
  }

  /// Đơn đã bấm hoàn thành trên máy mà chưa gửi được, để tab Thu nhập liệt kê kèm "công tính sau khi gửi".
  List<UnsentIncome> _unsent() => [
    for (final item in widget.completion?.queue.pending ?? const [])
      if (widget.orders.orders.where((order) => order.id == item.orderId).firstOrNull case final order?)
        UnsentIncome(code: order.code, customerName: order.customerName)
      else
        UnsentIncome(code: item.orderId, customerName: ''),
  ];

  /// Nút tab Khác kèm số thông báo chưa đọc (ẩn khi 0).
  Widget _moreIcon() {
    final announcements = widget.announcements;
    if (announcements == null) return const Icon(Icons.more_horiz);
    return ListenableBuilder(
      listenable: announcements,
      builder: (context, _) {
        final count = announcements.unreadCount;
        return Badge(
          key: count > 0 ? const Key('tab-more-unread') : null,
          isLabelVisible: count > 0,
          backgroundColor: CourierColors.end,
          label: Text(count > 99 ? '99+' : '$count'),
          child: const Icon(Icons.more_horiz),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final income = widget.income;
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          AssignedOrdersScreen(
            controller: widget.orders,
            initialDate: _selectedDate,
            runs: widget.runs,
            completion: widget.completion,
            onOpenIncome: income == null ? null : () => _select(1),
            catalog: widget.catalog,
          ),
          if (income != null) IncomeScreen(controller: income, shift: widget.shift, unsent: _unsent),
          MorePage(
            controller: widget.session,
            onCheckConnection: _openConnectionCheck,
            onLogout: _logout,
            announcements: widget.announcements,
            catalog: widget.catalog,
            schedule: widget.schedule,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: [
          const NavigationDestination(
            key: Key('tab-orders'),
            icon: Icon(Icons.two_wheeler_outlined),
            selectedIcon: Icon(Icons.two_wheeler),
            label: 'Giao Hàng',
          ),
          if (income != null)
            const NavigationDestination(
              key: Key('tab-income'),
              icon: Icon(Icons.account_balance_wallet_outlined),
              selectedIcon: Icon(Icons.account_balance_wallet),
              label: 'Thu nhập',
            ),
          NavigationDestination(key: const Key('tab-more'), icon: _moreIcon(), label: 'Khác'),
        ],
      ),
    );
  }
}
