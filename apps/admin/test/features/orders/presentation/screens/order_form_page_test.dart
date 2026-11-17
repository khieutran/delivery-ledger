import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/orders/data/order_models.dart';
import 'package:so_giao_hang_admin/features/orders/presentation/screens/order_form_page.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../support/fake_catalog.dart';
import '../../../../support/fake_orders.dart';

const _message = '''XÁC NHẬN ĐƠN HÀNG
Name: chị Lan;
MC: NHÀ MỚI;
Date: 08/11/2030;
Time: 2h chiều;
Add: 162 Hẻm 12 Đường Mẫu D;
SĐT: 0900000101 - 0900000501;
Note: Gói 1, đã cọc 500k, tặng 2 tháp sen;
Giá: 999.000đ;''';

/// Đơn đã lưu có so sánh với Gói 1 (đổi Trái cây 1 → 2, thêm Xôi gấc, bớt Hoa cúng).
OrderSummary diffOrder() => OrderSummary.fromJson({
  'id': 'o1',
  'code': 'DH000001',
  'customerName': 'chị Lan',
  'phones': ['0900000101'],
  'district': 'Quận 1',
  'address': '12 Đường Mẫu',
  'ceremonyDate': '2030-11-08',
  'ceremonyTime': '09:00',
  'packageId': 'p1',
  'packageName': 'Gói 1',
  'priceVnd': 999000,
  'templateId': 't7',
  'templateName': 'Nhà mới',
  'depositVnd': 0,
  'status': 'NEW',
  'items': [
    {
      'name': 'Trái cây',
      'unit': 'mâm',
      'quantity': 2,
      'note': '',
      'change': 'CHANGED',
      'fromQuantity': 1,
      'fromUnit': 'mâm',
    },
    {'name': 'Nhang đèn', 'unit': 'bộ', 'quantity': 1, 'note': '', 'change': null},
    {'name': 'Xôi gấc', 'unit': 'đĩa', 'quantity': 1, 'note': '', 'change': 'ADDED'},
  ],
  'itemDiff': {
    'standardPackageName': 'Gói 1',
    'standardPriceVnd': 999000,
    'standardItems': [
      {'name': 'Trái cây', 'unit': 'mâm', 'quantity': 1, 'note': ''},
      {'name': 'Hoa cúng', 'unit': 'bình', 'quantity': 1, 'note': ''},
      {'name': 'Nhang đèn', 'unit': 'bộ', 'quantity': 1, 'note': ''},
    ],
    'removedItems': [
      {'name': 'Hoa cúng', 'unit': 'bình', 'quantity': 1, 'note': ''},
    ],
    'added': 1,
    'removed': 1,
    'changed': 1,
    'matchesStandard': false,
  },
});

void main() {
  late FakeOrders orders;
  final save = find.byKey(const Key('order-save'));

  Future<void> show(WidgetTester tester, {OrderSummary? order}) async {
    tester.view.physicalSize = const Size(1280, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                final saved = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => OrderFormPage(orders: orders, catalog: FakeCatalogRepository(), order: order),
                  ),
                );
                if (saved == true && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('đã lưu')));
                }
              },
              child: const Text('mở'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('mở'));
    await tester.pumpAndSettle();
  }

  Future<void> chooseDropdown(WidgetTester tester, Key key, String value) async {
    await tester.tap(find.byKey(key));
    await tester.pumpAndSettle();
    await tester.tap(find.text(value).last);
    await tester.pumpAndSettle();
  }

  setUp(() => orders = FakeOrders());

  testWidgets('dán tin nhắn điền sẵn các trường, giờ chiều ra 14:00, lưu trong hai thao tác', (tester) async {
    await show(tester);
    await tester.enterText(find.byKey(const Key('order-message')), _message);
    await tester.tap(find.byKey(const Key('order-read-message')));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextFormField, 'chị Lan'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '14:00'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '0900000101 - 0900000501'), findsOneWidget);

    await tester.tap(save);
    await tester.pumpAndSettle();
    final sent = orders.created.single;
    expect(sent['source'], 'MESSAGE');
    expect(sent['ceremonyTime'], '14:00');
    expect(sent['ceremonyDate'], '2030-11-08');
    expect(sent['packageId'], 'p1');
    expect(sent['priceVnd'], 999000);
    expect(sent['depositVnd'], 500000);
    expect(sent['templateId'], 't7');
    expect(sent['district'], 'Chưa rõ');
    expect(find.text('đã lưu'), findsOneWidget);
  });

  testWidgets('chọn gói thì điền giá và hàng chuẩn; chọn mẫu không đổi hàng hóa (specs/013 FR-002)', (tester) async {
    await show(tester);
    await chooseDropdown(tester, const Key('order-package'), 'Gói 1');
    expect(find.widgetWithText(TextFormField, '999.000'), findsOneWidget);
    expect(find.byKey(const Key('item-name')), findsNWidgets(3));
    expect(find.widgetWithText(TextFormField, 'Hoa cúng'), findsOneWidget);
    await chooseDropdown(tester, const Key('order-template'), 'Nhà mới');
    expect(find.byKey(const Key('item-name')), findsNWidgets(3));
  });

  testWidgets('đổi gói khi đã sửa hàng hóa thì hỏi trước khi thay', (tester) async {
    await show(tester);
    await chooseDropdown(tester, const Key('order-package'), 'Gói 1');
    await tester.enterText(find.byKey(const Key('item-name')).first, 'Trái cây sửa');
    await chooseDropdown(tester, const Key('order-package'), 'Gói 2');
    expect(find.text('Thay hàng hóa?'), findsOneWidget);
    await tester.tap(find.text('Giữ hàng hóa'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, 'Trái cây sửa'), findsOneWidget);

    await chooseDropdown(tester, const Key('order-package'), 'Gói Xe');
    await tester.tap(find.text('Thay'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('item-name')), findsOneWidget);
  });

  testWidgets('dán tin nhắn có tên gói thì hàng hóa điền từ gói', (tester) async {
    await show(tester);
    await tester.enterText(find.byKey(const Key('order-message')), _message);
    await tester.tap(find.byKey(const Key('order-read-message')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('item-name')), findsNWidgets(3));
    expect(find.widgetWithText(TextFormField, 'Nhang đèn'), findsOneWidget);
  });

  testWidgets('sửa đơn đã lưu: nhãn thêm, đổi, món bớt có Hoàn lại, Về đúng chuẩn gói', (tester) async {
    orders.orders[0] = diffOrder();
    await show(tester, order: diffOrder());
    expect(find.text('Gói 1 · thêm 1, bớt 1, đổi 1'), findsOneWidget);
    expect(find.text('đổi từ 1'), findsOneWidget);
    expect(find.text('thêm'), findsOneWidget);
    expect(find.byKey(const Key('item-removed-0')), findsOneWidget);

    await tester.tap(find.byKey(const Key('item-restore-0')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, 'Hoa cúng'), findsOneWidget);
    expect(find.text('Lưu để cập nhật nhãn so với gói'), findsOneWidget);

    await tester.tap(find.byKey(const Key('items-reset-standard')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('item-name')), findsNWidgets(3));
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect((orders.updated['o1']!['items'] as List).map((item) => (item as Map)['name']), [
      'Trái cây',
      'Hoa cúng',
      'Nhang đèn',
    ]);
  });

  testWidgets('form đơn không tràn ở cửa sổ 1280×800', (tester) async {
    orders.orders[0] = diffOrder();
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: OrderFormPage(orders: orders, catalog: FakeCatalogRepository(), order: diffOrder()),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('thiếu trường bắt buộc thì báo lỗi cạnh trường', (tester) async {
    await show(tester);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Nhập tên khách'), findsOneWidget);
    expect(find.text('Nhập địa chỉ'), findsOneWidget);
    expect(find.text('Chọn ngày cúng'), findsWidgets);
    expect(orders.created, isEmpty);
  });

  testWidgets('sửa đơn có sẵn và hủy đơn có xác nhận', (tester) async {
    await show(tester, order: sampleOrder());
    expect(find.text('Sửa đơn DH000001'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('order-address')), '99 Đường Mới');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(orders.updated['o1']?['address'], '99 Đường Mới');

    await show(tester, order: sampleOrder());
    await tester.tap(find.byKey(const Key('order-cancel')));
    await tester.pumpAndSettle();
    expect(find.text('Hủy đơn DH000001?'), findsOneWidget);
    await tester.tap(find.text('Xác nhận hủy'));
    await tester.pumpAndSettle();
    expect(orders.cancelled, ['o1']);
  });

  testWidgets('đổi giờ đơn đang giữ sang ca người giữ không làm: báo lỗi, không đóng form (specs/014 US3)', (tester) async {
    final order = sampleOrder(status: 'ASSIGNED', assignee: const OrderPerson(id: 'c1', fullName: 'Lê Thị Lan'));
    orders.orders = [order];
    orders.updateFailure = const ApiException(
      'SCHEDULE_CONFLICT',
      'Lê Thị Lan không đăng ký ca chiều 8/11. Sửa lịch hoặc chia lại trước.',
      409,
    );
    await show(tester, order: order);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Lê Thị Lan không đăng ký ca chiều 8/11. Sửa lịch hoặc chia lại trước.'), findsOneWidget);
    expect(find.text('Sửa đơn DH000001'), findsOneWidget);
  });

  testWidgets('đơn đã hủy chỉ xem, không lưu được', (tester) async {
    await show(tester, order: sampleOrder(status: 'CANCELLED'));
    expect(find.textContaining('Đơn đã hủy'), findsOneWidget);
    expect(save, findsNothing);
  });

  testWidgets('đơn đã chia sửa được và có lịch sử chia, liên hệ', (tester) async {
    final order = sampleOrder(
      status: 'CONTACTED',
      assignee: const OrderPerson(id: 'c1', fullName: 'Lê Thị Lan'),
      events: [
        OrderEvent(
          id: 'e2',
          type: 'CONTACT_FAILED',
          actor: const OrderPerson(id: 'c1', fullName: 'Lê Thị Lan'),
          note: 'Không nghe máy',
          phone: '0900000101',
          recordedAt: DateTime.utc(2026, 11, 8, 2, 30),
        ),
        OrderEvent(
          id: 'e1',
          type: 'ASSIGNED',
          actor: const OrderPerson(id: 'a1', fullName: 'Quản Lý Mẫu'),
          to: const OrderPerson(id: 'c1', fullName: 'Lê Thị Lan'),
          recordedAt: DateTime.utc(2026, 11, 8, 1),
        ),
      ],
    );
    orders.orders = [order];
    await show(tester, order: order);
    await tester.scrollUntilVisible(find.text('Lịch sử'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Lịch sử'), findsOneWidget);
    expect(find.textContaining('chưa gọi được 0900000101'), findsOneWidget);
    expect(find.text('Không nghe máy'), findsOneWidget);
    expect(find.textContaining('Quản Lý Mẫu chia cho Lê Thị Lan'), findsOneWidget);
    expect(find.textContaining('08/11/2026 09:30'), findsOneWidget);
    expect(find.text('Lưu thay đổi'), findsOneWidget);
  });

  testWidgets('lịch sử ghi lần nhân viên từ chối kèm lý do', (tester) async {
    final order = sampleOrder(
      events: [
        OrderEvent(
          id: 'e3',
          type: 'REJECTED',
          actor: const OrderPerson(id: 'c1', fullName: 'Lê Thị Lan'),
          from: const OrderPerson(id: 'c1', fullName: 'Lê Thị Lan'),
          note: 'Trùng giờ đơn chị Lan',
          recordedAt: DateTime.utc(2026, 11, 9, 3),
        ),
      ],
    );
    orders.orders = [order];
    await show(tester, order: order);
    await tester.scrollUntilVisible(find.text('Lịch sử'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('Lê Thị Lan từ chối đơn'), findsOneWidget);
    expect(find.text('Trùng giờ đơn chị Lan'), findsOneWidget);
  });

  testWidgets('lịch sử ghi xuất phát, hủy xuất phát, tới nơi và sửa km', (tester) async {
    const courier = OrderPerson(id: 'c1', fullName: 'Lê Thị Lan');
    final order = sampleOrder(
      status: 'ARRIVED',
      assignee: courier,
      events: [
        OrderEvent(
          id: 'e4',
          type: 'KM_EDITED',
          actor: const OrderPerson(id: 'a1', fullName: 'Quản Lý Mẫu'),
          note: 'Theo sổ km xe',
          recordedAt: DateTime.utc(2026, 11, 9, 5),
        ),
        OrderEvent(id: 'e3', type: 'ARRIVED', actor: courier, recordedAt: DateTime.utc(2026, 11, 9, 4)),
        OrderEvent(id: 'e2', type: 'RUN_CANCELLED', actor: courier, recordedAt: DateTime.utc(2026, 11, 9, 3)),
        OrderEvent(id: 'e1', type: 'RUN_STARTED', actor: courier, recordedAt: DateTime.utc(2026, 11, 9, 2)),
      ],
    );
    orders.orders = [order];
    await show(tester, order: order);
    await tester.scrollUntilVisible(find.text('Lịch sử'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('Lê Thị Lan xuất phát'), findsOneWidget);
    expect(find.textContaining('Lê Thị Lan hủy xuất phát'), findsOneWidget);
    expect(find.textContaining('Lê Thị Lan tới nơi'), findsOneWidget);
    expect(find.textContaining('Quản Lý Mẫu sửa km'), findsOneWidget);
    expect(find.text('Theo sổ km xe'), findsOneWidget);
  });
}
