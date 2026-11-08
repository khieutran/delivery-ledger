import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import 'app/app_theme.dart';
import 'app/home_shell.dart';
import 'features/assigned_orders/data/contact_queue.dart';
import 'features/assigned_orders/data/courier_orders_repository.dart';
import 'features/assigned_orders/presentation/controllers/assigned_orders_controller.dart';
import 'features/auth/presentation/widgets/auth_gate.dart';
import 'features/push/push_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  await Hive.initFlutter();
  final ordersBox = await Hive.openBox<dynamic>('assigned_orders');
  final contactsBox = await Hive.openBox<dynamic>('pending_contacts');
  final pushPrefs = await Hive.openBox<dynamic>('push_preferences');
  final api = HttpApiClient(baseUrl: ApiConfig.resolve());
  final session = SessionController(api: api, store: SecureSessionStore(), app: 'COURIER_APP');
  final repository = CourierOrdersRepository(api: api, box: ordersBox, token: () => session.token);
  final queue = ContactQueue(api: api, box: contactsBox, token: () => session.token);
  final orders = AssignedOrdersController(repository, queue: queue);
  final push = PushService(
    gateway: FirebaseMessagingGateway(),
    api: api,
    prefs: pushPrefs,
    sessionToken: () => session.token,
    platform: defaultTargetPlatform == TargetPlatform.iOS ? 'IOS' : 'ANDROID',
    onRoute: (_) {},
    onBanner: (_) {},
    onReload: () {},
  );
  runApp(SoGiaoHangApp(session: session, orders: orders, contacts: queue, push: push));
  await session.start();
}

class SoGiaoHangApp extends StatefulWidget {
  const SoGiaoHangApp({
    super.key,
    required this.session,
    required this.orders,
    required this.contacts,
    required this.push,
  });
  final SessionController session;
  final AssignedOrdersController orders;
  final ContactQueue contacts;
  final PushService push;
  @override
  State<SoGiaoHangApp> createState() => _SoGiaoHangAppState();
}

class _SoGiaoHangAppState extends State<SoGiaoHangApp> {
  @override
  void initState() {
    super.initState();
    widget.session.addListener(_onSession);
  }

  void _onSession() {
    if (widget.session.status == SessionStatus.signedOut) {
      widget.push.beforeLogout();
      widget.orders.clear();
      widget.contacts.clear();
    }
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSession);
    widget.push.dispose();
    widget.contacts.dispose();
    widget.orders.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Sổ Giao Hàng',
    theme: AppTheme.light,
    debugShowCheckedModeBanner: false,
    home: AuthGate(
      controller: widget.session,
      child: HomeShell(session: widget.session, orders: widget.orders, contacts: widget.contacts, push: widget.push),
    ),
  );
}
