import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import 'app/app_theme.dart';
import 'app/home_shell.dart';
import 'features/assigned_orders/data/contact_queue.dart';
import 'features/assigned_orders/data/courier_orders_repository.dart';
import 'features/assigned_orders/data/late_reminders.dart';
import 'features/assigned_orders/data/location_tracker.dart';
import 'features/assigned_orders/data/photo_taker.dart';
import 'features/assigned_orders/data/run_queue.dart';
import 'features/assigned_orders/data/run_repository.dart';
import 'features/assigned_orders/presentation/controllers/assigned_orders_controller.dart';
import 'features/assigned_orders/presentation/controllers/run_controller.dart';
import 'features/auth/presentation/widgets/auth_gate.dart';
import 'features/completion/data/completion_draft.dart';
import 'features/completion/data/completion_queue.dart';
import 'features/completion/presentation/controllers/completion_controller.dart';
import 'features/announcements/data/announcements_cache.dart';
import 'features/announcements/data/announcements_repository.dart';
import 'features/announcements/presentation/controllers/announcements_controller.dart';
import 'features/catalog/data/catalog_cache.dart';
import 'features/catalog/data/catalog_repository.dart';
import 'features/catalog/presentation/controllers/catalog_controller.dart';
import 'features/income/data/income_cache.dart';
import 'features/income/data/income_repository.dart';
import 'features/income/presentation/controllers/income_controller.dart';
import 'features/shift/data/shift_repository.dart';
import 'features/shift/presentation/controllers/shift_controller.dart';
import 'features/push/push_service.dart';
import 'features/schedule/data/schedule_cache.dart';
import 'features/schedule/data/schedule_repository.dart';
import 'features/schedule/presentation/controllers/schedule_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  await Hive.initFlutter();
  final ordersBox = await Hive.openBox<dynamic>('assigned_orders');
  final contactsBox = await Hive.openBox<dynamic>('pending_contacts');
  final pushPrefs = await Hive.openBox<dynamic>('push_preferences');
  final runsBox = await Hive.openBox<dynamic>('delivery_runs');
  final draftsBox = await Hive.openBox<dynamic>('completion_drafts');
  final completionBox = await Hive.openBox<dynamic>('completion_ops');
  final incomeBox = await Hive.openBox<dynamic>('income_cache');
  final catalogBox = await Hive.openBox<dynamic>('catalog_cache');
  final announcementsBox = await Hive.openBox<dynamic>('announcements_cache');
  final scheduleBox = await Hive.openBox<dynamic>('schedule_cache');
  final api = HttpApiClient(baseUrl: ApiConfig.resolve());
  final session = SessionController(api: api, store: SecureSessionStore(), app: 'COURIER_APP');
  final repository = CourierOrdersRepository(api: api, box: ordersBox, token: () => session.token);
  final queue = ContactQueue(api: api, box: contactsBox, token: () => session.token);
  final orders = AssignedOrdersController(repository, queue: queue);
  final tracker = GeolocatorTracker();
  final runs = RunController(
    repository: RunRepository(runsBox),
    queue: RunQueue(api: api, box: runsBox, token: () => session.token),
    tracker: tracker,
    camera: SystemCamera(tracker),
  );
  final completion = CompletionController(
    drafts: CompletionDraftStore(draftsBox),
    queue: CompletionQueue(api: api, box: completionBox, token: () => session.token),
    camera: SystemCamera(tracker),
    api: api,
    token: () => session.token,
  );
  runs.completions = completion;
  final incomeCache = IncomeCache(incomeBox);
  final shift = ShiftController(
    repository: ShiftRepository(api: api, token: () => session.token),
    cache: incomeCache,
    pendingCompletions: () => [
      for (final item in completion.queue.pending)
        orders.orders.where((order) => order.id == item.orderId).firstOrNull?.code ?? item.orderId,
    ],
    openOrders: () {
      final today = orders.today();
      return [...today.carryOver, ...today.stops].where((order) => (orders.statusOf?.call(order.id, order.status) ?? order.status) != 'COMPLETED')
          .length;
    },
  );
  final catalog = CatalogController(
    CatalogRepository(api: api, token: () => session.token, cache: CatalogCache(catalogBox)),
  );
  final schedule = ScheduleController(
    repository: ScheduleRepository(api: api, token: () => session.token),
    cache: ScheduleCache(scheduleBox),
  );
  final announcements = AnnouncementsController(
    repository: AnnouncementsRepository(api: api, token: () => session.token),
    cache: AnnouncementsCache(announcementsBox),
  );
  final income = IncomeController(
    repository: IncomeRepository(api: api, token: () => session.token),
    cache: incomeCache,
  );
  orders
    ..reminders = LateReminders(LocalNotificationScheduler())
    ..statusOf = runs.statusOf;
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
  runApp(
    SoGiaoHangApp(
      session: session,
      orders: orders,
      contacts: queue,
      push: push,
      runs: runs,
      completion: completion,
      shift: shift,
      income: income,
      catalog: catalog,
      announcements: announcements,
      schedule: schedule,
    ),
  );
  await session.start();
  // Còn lượt đang mở từ lần trước (app bị tắt, máy khởi động lại): ghi tiếp quãng đường.
  await runs.resume();
}

class SoGiaoHangApp extends StatefulWidget {
  const SoGiaoHangApp({
    super.key,
    required this.session,
    required this.orders,
    required this.contacts,
    required this.push,
    required this.runs,
    required this.completion,
    required this.shift,
    required this.income,
    required this.catalog,
    required this.announcements,
    required this.schedule,
  });
  final SessionController session;
  final AssignedOrdersController orders;
  final ContactQueue contacts;
  final PushService push;
  final RunController runs;
  final CompletionController completion;
  final ShiftController shift;
  final IncomeController income;
  final CatalogController catalog;
  final AnnouncementsController announcements;
  final ScheduleController schedule;
  @override
  State<SoGiaoHangApp> createState() => _SoGiaoHangAppState();
}

class _SoGiaoHangAppState extends State<SoGiaoHangApp> {
  @override
  void initState() {
    super.initState();
    widget.session.addListener(_onSession);
    widget.orders.addListener(_onOrders);
    widget.runs.queue.onRejected = (rejected) {
      for (final item in rejected) {
        widget.runs.runRejected(item.runId);
      }
    };
    widget.runs.queue.onSynced = () => widget.orders.refresh();
    // Hoàn thành đơn: máy chủ nhận thì tải lại (công, trạng thái); từ chối thì báo như đơn bị lấy lại.
    widget.completion.queue.onSynced = () {
      widget.orders.refresh();
      widget.income.loadDay();
    };
    widget.completion.queue.onRejected = (rejected) => widget.orders.markRejected([
      for (final item in rejected) item.orderId,
    ]);
    widget.completion.addListener(widget.orders.syncReminders);
    // Xuất phát, Tới nơi, Hủy xuất phát đổi nội dung hoặc bỏ nhắc trễ.
    widget.runs.addListener(widget.orders.syncReminders);
  }

  /// Mỗi lần tải xong đơn: đơn đang chạy bị lấy lại thì dừng ghi vị trí.
  void _onOrders() {
    if (widget.orders.loading) return;
    widget.runs.reconcile(widget.orders.orders);
  }

  void _onSession() {
    if (widget.session.status == SessionStatus.signedOut) {
      widget.push.beforeLogout();
      widget.orders.clear();
      widget.contacts.clear();
      widget.runs.stopForLogout();
      widget.completion.clear();
      widget.income.cache.clear();
      widget.catalog.repository.cache.clear();
      widget.announcements.clear();
      widget.schedule.clear();
      widget.orders.reminders?.scheduler.cancelAll();
    }
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSession);
    widget.orders.removeListener(_onOrders);
    widget.runs.removeListener(widget.orders.syncReminders);
    widget.completion.removeListener(widget.orders.syncReminders);
    widget.completion.queue.dispose();
    widget.runs.dispose();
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
      prepare: widget.orders.refresh,
      child: HomeShell(
        session: widget.session,
        orders: widget.orders,
        contacts: widget.contacts,
        push: widget.push,
        runs: widget.runs,
        completion: widget.completion,
        shift: widget.shift,
        income: widget.income,
        catalog: widget.catalog,
        announcements: widget.announcements,
        schedule: widget.schedule,
      ),
    ),
  );
}
