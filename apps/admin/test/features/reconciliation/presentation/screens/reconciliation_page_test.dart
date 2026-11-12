import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/reconciliation/data/reconciliation_models.dart';
import 'package:so_giao_hang_admin/features/reconciliation/data/reconciliation_repository.dart';
import 'package:so_giao_hang_admin/features/reconciliation/presentation/screens/reconciliation_page.dart';

const lan = ReconPerson(id: 'c1', fullName: 'Lê Thị Lan');
const minh = ReconPerson(id: 'c2', fullName: 'Trần Văn Minh');

ReconOrder order(
  String id, {
  ReconPerson courier = lan,
  String method = 'CASH',
  int cash = 1000000,
  int wage = 120000,
  String? shift = 's1',
}) => ReconOrder(
  id: id,
  code: 'DH00000$id',
  customerName: 'Khách $id',
  ceremonyDate: DateTime(2026, 11, 12),
  courier: courier,
  method: method,
  cashVnd: cash,
  transferVnd: method == 'TRANSFER' ? 1000000 : 0,
  wageVnd: wage,
  shiftId: shift,
);

ReconTicket sampleTicket(int number, {List<TicketOrder> orders = const []}) => ReconTicket(
  id: 't$number',
  number: number,
  createdAt: DateTime.utc(2026, 11, 12, 10),
  createdBy: const ReconPerson(id: 'a1', fullName: 'Quản Lý Mẫu'),
  orderCount: 3,
  cashVnd: 1800000,
  transferCount: 1,
  transferVnd: 1000000,
  wageVnd: 337000,
  dueVnd: 1463000,
  receivedVnd: 1463000,
  note: '',
  orders: orders,
);

/// Máy chủ giả: cộng tổng như máy chủ thật, ghi lại các lần gọi.
class FakeReconciliation implements ReconciliationRepository {
  List<ReconOrder> open = [
    order('1'),
    order('2', method: 'TRANSFER', cash: 0, wage: 117000),
    order('3', cash: 800000, wage: 100000),
    order('4', courier: minh, shift: null),
  ];
  final filters = <ReconFilter>[];
  final previews = <List<String>>[];
  final created = <({List<String> orderIds, int receivedVnd, String note})>[];
  List<ReconTicket> list = [sampleTicket(7)];
  List<ShiftRow> shiftRows = [
    ShiftRow(
      id: 's1',
      courier: lan,
      closedAt: DateTime.utc(2026, 11, 12, 11),
      orderCount: 3,
      cashVnd: 1800000,
      wageVnd: 337000,
      dueVnd: 1463000,
      reconciled: false,
    ),
  ];

  @override
  Future<List<ReconPerson>> couriers() async => [lan, minh];

  @override
  Future<List<ReconOrder>> openOrders(ReconFilter filter) async {
    filters.add(filter);
    return open.where((item) => filter.courierId == null || item.courier?.id == filter.courierId).toList();
  }

  @override
  Future<ReconPreview> preview(List<String> orderIds) async {
    previews.add(orderIds);
    final picked = open.where((item) => orderIds.contains(item.id)).toList();
    final cash = picked.fold(0, (sum, item) => sum + item.cashVnd);
    final wage = picked.fold(0, (sum, item) => sum + item.wageVnd);
    return ReconPreview(
      orderCount: picked.length,
      cashVnd: cash,
      transferCount: picked.where((item) => item.method == 'TRANSFER').length,
      transferVnd: picked.fold(0, (sum, item) => sum + item.transferVnd),
      wageVnd: wage,
      dueVnd: cash - wage,
      unshiftedCount: picked.where((item) => item.shiftId == null).length,
    );
  }

  @override
  Future<ReconTicket> create({
    required String id,
    required List<String> orderIds,
    required int receivedVnd,
    required String note,
  }) async {
    created.add((orderIds: orderIds, receivedVnd: receivedVnd, note: note));
    open = open.where((item) => !orderIds.contains(item.id)).toList();
    final made = sampleTicket(8);
    list = [made, ...list];
    return made;
  }

  @override
  Future<List<ReconTicket>> tickets() async => list;

  @override
  Future<ReconTicket> ticket(String id) async => sampleTicket(
    list.firstWhere((item) => item.id == id).number,
    orders: const [
      TicketOrder(
        id: 'x',
        code: 'DH000099',
        customerName: 'Khách Phiếu',
        courier: lan,
        method: 'CASH',
        cashVnd: 1000000,
        wageVnd: 120000,
      ),
    ],
  );

  @override
  Future<List<ShiftRow>> shifts(ReconFilter filter) async => shiftRows;
}

void main() {
  late FakeReconciliation repository;

  Future<void> show(WidgetTester tester, {Size size = const Size(1280, 900)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ReconciliationPage(repository: repository)),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() => repository = FakeReconciliation());

  testWidgets('lists completed orders waiting for reconciliation with payment, cash and wage', (tester) async {
    await show(tester);
    expect(find.text('Khách 1'), findsOneWidget);
    expect(find.text('Khách 4'), findsOneWidget);
    expect(find.text('Chuyển khoản'), findsOneWidget);
    expect(find.text('117.000đ'), findsOneWidget);
    // Đơn chưa vào ca vẫn tick được nhưng có nhãn để quản lý cân nhắc.
    expect(find.text('Nhân viên chưa chốt ca'), findsOneWidget);
    expect(find.byKey(const Key('recon-summary')), findsNothing);
    expect(tester.widget<FilledButton>(find.byKey(const Key('recon-create'))).onPressed, isNull);
  });

  testWidgets('filters by courier', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('recon-courier')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trần Văn Minh').last);
    await tester.pumpAndSettle();
    expect(repository.filters.last.courierId, 'c2');
    expect(find.text('Khách 1'), findsNothing);
    expect(find.text('Khách 4'), findsOneWidget);
  });

  testWidgets('ticking shows the totals the server computed; tick all ticks every row of the filter', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('recon-check-1')));
    await tester.pumpAndSettle();
    expect(repository.previews.last, ['1']);
    final summary = find.byKey(const Key('recon-summary'));
    expect(find.descendant(of: summary, matching: find.text('880.000đ')), findsOneWidget);

    await tester.tap(find.byKey(const Key('recon-check-all')));
    await tester.pumpAndSettle();
    expect(repository.previews.last.toSet(), {'1', '2', '3', '4'});
    expect(find.descendant(of: summary, matching: find.text('2.800.000đ')), findsOneWidget);
    expect(find.descendant(of: summary, matching: find.text('1 đơn · 1.000.000đ')), findsOneWidget);
    expect(find.descendant(of: summary, matching: find.text('457.000đ')), findsOneWidget);
    expect(find.descendant(of: summary, matching: find.text('2.343.000đ')), findsOneWidget);
    expect(find.descendant(of: summary, matching: find.textContaining('1 đơn nhân viên chưa chốt ca')), findsOneWidget);

    await tester.tap(find.byKey(const Key('recon-check-all')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('recon-summary')), findsNothing);
  });

  testWidgets('creates a ticket: amount prefilled, transfers must be checked, a note when it differs', (tester) async {
    await show(tester);
    for (final id in ['1', '2', '3']) {
      await tester.tap(find.byKey(Key('recon-check-$id')));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const Key('recon-create')));
    await tester.pumpAndSettle();
    final received = find.byKey(const Key('recon-received'));
    expect(tester.widget<TextField>(received).controller!.text, '1.463.000');

    await tester.tap(find.byKey(const Key('recon-save')));
    await tester.pumpAndSettle();
    expect(find.text('Cần xác nhận đã đối chiếu chuyển khoản với sao kê'), findsOneWidget);
    expect(repository.created, isEmpty);

    await tester.tap(find.byKey(const Key('recon-transfers-checked')));
    await tester.enterText(received, '1.400.000');
    await tester.tap(find.byKey(const Key('recon-save')));
    await tester.pumpAndSettle();
    expect(find.text('Tiền thực nhận khác tiền phải nộp, cần ghi lý do'), findsOneWidget);
    expect(repository.created, isEmpty);

    await tester.enterText(find.byKey(const Key('recon-note')), 'Thiếu 63.000đ, nộp sau');
    await tester.tap(find.byKey(const Key('recon-save')));
    await tester.pumpAndSettle();
    expect(repository.created.single.orderIds.toSet(), {'1', '2', '3'});
    expect(repository.created.single.receivedVnd, 1400000);
    expect(repository.created.single.note, 'Thiếu 63.000đ, nộp sau');
    expect(find.text('Đã tạo phiếu đối soát số 8'), findsOneWidget);
    expect(find.text('Khách 1'), findsNothing);
    expect(find.text('Khách 4'), findsOneWidget);
    expect(find.byKey(const Key('recon-summary')), findsNothing);
  });

  testWidgets('a negative amount due means the company pays the courier', (tester) async {
    repository.open = [order('9', method: 'TRANSFER', cash: 0, wage: 120000)];
    await show(tester);
    await tester.tap(find.byKey(const Key('recon-check-9')));
    await tester.pumpAndSettle();
    expect(find.text('Công ty trả nhân viên'), findsOneWidget);
    expect(find.text('120.000đ'), findsWidgets);
    await tester.tap(find.byKey(const Key('recon-create')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('recon-transfers-checked')));
    await tester.tap(find.byKey(const Key('recon-save')));
    await tester.pumpAndSettle();
    expect(repository.created.single.receivedVnd, -120000);
  });

  testWidgets('lists tickets and opens one with its orders', (tester) async {
    await show(tester);
    await tester.tap(find.text('Phiếu đối soát'));
    await tester.pumpAndSettle();
    expect(find.text('Phiếu số 7'), findsOneWidget);
    expect(find.textContaining('Quản Lý Mẫu'), findsOneWidget);
    await tester.tap(find.byKey(const Key('recon-ticket-t7')));
    await tester.pumpAndSettle();
    expect(find.text('Khách Phiếu'), findsOneWidget);
    expect(find.text('1.463.000đ'), findsWidgets);
  });

  testWidgets('groups waiting orders by closed shift; one tick picks the whole shift', (tester) async {
    await show(tester);
    // Không còn tab Ca làm: ca nằm ngay trong Chờ đối soát.
    expect(find.text('Ca làm'), findsNothing);
    final header = find.byKey(const Key('recon-shift-s1'));
    expect(find.descendant(of: header, matching: find.textContaining('Lê Thị Lan')), findsOneWidget);
    expect(find.descendant(of: header, matching: find.textContaining('3 đơn')), findsOneWidget);
    expect(find.descendant(of: header, matching: find.textContaining('1.463.000đ')), findsOneWidget);
    // Đơn chưa vào ca nằm nhóm riêng, sau các ca.
    final unshifted = find.byKey(const Key('recon-unshifted'));
    expect(tester.getTopLeft(unshifted).dy, greaterThan(tester.getTopLeft(header).dy));
    expect(tester.getTopLeft(find.text('Khách 4')).dy, greaterThan(tester.getTopLeft(unshifted).dy));

    await tester.tap(find.byKey(const Key('recon-shift-check-s1')));
    await tester.pumpAndSettle();
    expect(repository.previews.last.toSet(), {'1', '2', '3'});
    await tester.tap(find.byKey(const Key('recon-shift-check-s1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('recon-summary')), findsNothing);
  });

  testWidgets('fits a narrow window', (tester) async {
    await show(tester, size: const Size(400, 800));
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('recon-check-1')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
