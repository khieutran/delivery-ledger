import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../features/announcements/data/announcements_repository.dart';
import '../features/announcements/presentation/screens/announcements_page.dart';
import '../features/auth/presentation/widgets/auth_gate.dart';
import '../features/catalog/data/catalog_repository.dart';
import '../features/catalog/presentation/screens/catalog_page.dart';
import '../features/orders/data/assignment_repository.dart';
import '../features/orders/data/orders_repository.dart';
import '../features/orders/presentation/controllers/orders_controller.dart';
import '../features/orders/presentation/screens/import_page.dart';
import '../features/orders/presentation/screens/order_form_page.dart';
import '../features/orders/data/order_models.dart';
import '../features/orders/presentation/screens/orders_page.dart';
import '../features/profile/presentation/screens/profile_page.dart';
import '../features/reconciliation/data/reconciliation_repository.dart';
import '../features/reconciliation/presentation/screens/reconciliation_page.dart';
import '../features/schedule/data/schedule_repository.dart';
import '../features/schedule/presentation/screens/schedule_page.dart';
import '../features/settings/data/settings_repository.dart';
import '../features/settings/data/wage_rates_repository.dart';
import '../features/settings/presentation/screens/settings_page.dart';
import '../features/staff/data/staff_repository.dart';
import '../features/staff/data/staff_route_repository.dart';
import '../features/staff/presentation/screens/staff_page.dart';
import 'admin_shell.dart';
import 'admin_theme.dart';

class AdminApp extends StatefulWidget {
  const AdminApp({super.key, required this.session, required this.api, required this.check});

  final SessionController session;
  final ApiClient api;
  final HealthCheck check;

  @override
  State<AdminApp> createState() => _AdminAppState();
}

class _AdminAppState extends State<AdminApp> {
  late final _staff = StaffRepository(api: widget.api, token: _token);
  late final _catalog = CatalogRepository(api: widget.api, token: _token);
  late final _announcements = AnnouncementsRepository(api: widget.api, token: _token);
  late final _schedule = ScheduleRepository(api: widget.api, token: _token);
  late final _orders = OrdersRepository(api: widget.api, token: _token);
  late final _assignment = AssignmentRepository(api: widget.api, token: _token);
  late final _settings = SettingsRepository(api: widget.api, token: _token);
  late final _wageRates = WageRatesRepository(api: widget.api, token: _token);
  late final _routes = StaffRouteRepository(api: widget.api, token: _token);
  late final _reconciliation = ReconciliationRepository(api: widget.api, token: _token);
  late final _ordersController = OrdersController(_orders);

  @override
  void dispose() {
    _ordersController.dispose();
    super.dispose();
  }

  Future<void> _openForm(BuildContext context, [OrderSummary? order]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => OrderFormPage(orders: _orders, catalog: _catalog, order: order),
      ),
    );
    if (saved == true) await _ordersController.load();
  }

  Future<void> _openImport(BuildContext context) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ImportPage(orders: _orders, catalog: _catalog),
      ),
    );
    if (saved != true) return;
    await _ordersController.load();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã lưu các đơn từ file')));
    }
  }

  String? _token() => widget.session.token;

  Widget _home(BuildContext context) {
    final session = widget.session;
    return AdminShell(
      userName: session.user?.fullName ?? '',
      check: widget.check,
      profile: (context) {
        final user = session.user;
        if (user == null) return const SizedBox.shrink();
        return ProfilePage(
          user: user,
          onChangePassword: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => ChangePasswordScreen(controller: session, forced: false))),
          onLogout: session.logout,
        );
      },
      onLogout: session.logout,
      sections: [
        AdminSection(
          label: 'Đơn hàng',
          icon: Icons.receipt_long_outlined,
          builder: (context) => OrdersPage(
            repository: _orders,
            assignment: _assignment,
            controller: _ordersController,
            onImport: () => _openImport(context),
            onCreate: () => _openForm(context),
            onOpen: (order) => _openForm(context, order),
          ),
        ),
        AdminSection(
          label: 'Bảng giá',
          icon: Icons.sell_outlined,
          builder: (_) => CatalogPage(repository: _catalog),
        ),
        AdminSection(
          label: 'Thông báo',
          icon: Icons.campaign_outlined,
          builder: (_) => AnnouncementsPage(repository: _announcements),
        ),
        AdminSection(
          label: 'Lịch làm việc',
          icon: Icons.calendar_month_outlined,
          builder: (_) => SchedulePage(repository: _schedule),
        ),
        AdminSection(
          label: 'Nhân viên',
          icon: Icons.badge_outlined,
          builder: (_) => StaffPage(repository: _staff, routes: _routes),
        ),
        AdminSection(
          label: 'Đối soát',
          icon: Icons.fact_check_outlined,
          builder: (_) => ReconciliationPage(repository: _reconciliation),
        ),
        AdminSection(
          label: 'Cài đặt',
          icon: Icons.settings_outlined,
          builder: (_) => SettingsPage(repository: _settings, wageRates: _wageRates),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sổ Giao Hàng',
      debugShowCheckedModeBanner: false,
      theme: adminTheme(),
      home: AuthGate(controller: widget.session, home: _home),
    );
  }
}
