import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/features/orders/presentation/screens/add_order_page.dart';
import 'package:so_giao_hang/features/orders/presentation/screens/order_list_page.dart';

import '../../../../support/test_app.dart';

const _sample = '''💮 XÁC NHẬN ĐƠN HÀNG 💮
Name: Chị Mẫu ;
MC: ĐẦY THÁNG BÉ GÁI ;
Date: 26/1/2030;
Time: 9:00 A.M ;
Add: 12 Đường Mẫu ;
SĐT: 0900000011 ;
Giá: 2.000.000 ;''';

void main() {
  useTestDatabase();

  final text = find.byKey(const Key('add-text'));
  final parse = find.byKey(const Key('add-parse'));
  final save = find.byKey(const Key('add-save'));

  Future<void> openFromList(WidgetTester tester) async {
    await pumpScreen(tester, const OrderListPage(), size: const Size(390, 1000));
    await tester.tap(find.byKey(const Key('add-order')));
    await settle(tester);
  }

  testWidgets('bấm thêm đơn mở một màn có hai cách', (tester) async {
    await openFromList(tester);
    expect(find.byType(AddOrderPage), findsOneWidget);
    expect(find.byKey(const Key('add-mode-paste')), findsOneWidget);
    expect(find.byKey(const Key('add-mode-manual')), findsOneWidget);
  });

  testWidgets('dán đúng mẫu thì có xem trước, lưu trong hai lần chạm', (tester) async {
    await openFromList(tester);
    await tester.enterText(text, _sample);
    await tester.pump();

    await tester.tap(parse);
    await settle(tester);
    expect(find.text('Phân tích thành công'), findsOneWidget);
    expect(find.textContaining('Mẫu'), findsWidgets);
    expect(find.text('0900000011'), findsOneWidget);
    expect(find.text('12 Đường Mẫu'), findsOneWidget);

    await tester.tap(save);
    await settle(tester);
    expect(find.byType(AddOrderPage), findsNothing);
    expect(find.byKey(const Key('order-card')), findsOneWidget);
    expect(db.ordersBox.values.single.totalPrice, 2000000);
  });

  testWidgets('văn bản không đọc được thì báo lỗi, giữ nguyên nội dung', (tester) async {
    await openFromList(tester);
    await tester.enterText(text, 'xin chào');
    await tester.pump();
    await tester.tap(parse);
    await settle(tester);

    expect(find.byKey(const Key('add-text-error')), findsOneWidget);
    expect(find.text('xin chào'), findsOneWidget);
    expect(save, findsNothing);
  });

  testWidgets('nhập tay lưu được và thấy đơn trong danh sách', (tester) async {
    await openFromList(tester);
    await tester.tap(find.byKey(const Key('add-mode-manual')));
    await settle(tester);

    await tester.enterText(find.byKey(const Key('form-name')), 'Anh Nhập Tay');
    await tester.enterText(find.byKey(const Key('form-address')), '34 Đường Mẫu');
    await tester.enterText(find.byKey(const Key('form-package')), 'Gói 2');
    await tester.enterText(find.byKey(const Key('form-total')), '1500000');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await settle(tester);

    expect(find.byType(AddOrderPage), findsNothing);
    expect(find.text('Anh Nhập Tay'), findsOneWidget);
  });

  testWidgets('nhập tay thiếu trường thì báo lỗi ngay cạnh trường', (tester) async {
    await openFromList(tester);
    await tester.tap(find.byKey(const Key('add-mode-manual')));
    await settle(tester);

    await tester.ensureVisible(save);
    await tester.tap(save);
    await settle(tester);

    expect(find.text('Vui lòng nhập tên khách'), findsOneWidget);
    expect(find.text('Vui lòng nhập địa chỉ'), findsOneWidget);
    expect(find.byType(AddOrderPage), findsOneWidget);
    expect(db.ordersBox.isEmpty, isTrue);
  });

  testWidgets('đang nhập dở mà quay lại thì hỏi trước khi bỏ', (tester) async {
    await openFromList(tester);
    await tester.enterText(text, 'nội dung dở');
    await tester.pump();

    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Bỏ đơn đang nhập?'), findsOneWidget);

    await tester.tap(find.text('Nhập tiếp'));
    await settle(tester);
    expect(find.byType(AddOrderPage), findsOneWidget);

    await tester.binding.handlePopRoute();
    await settle(tester);
    await tester.tap(find.text('Bỏ đơn'));
    await settle(tester);
    expect(find.byType(AddOrderPage), findsNothing);
  });

  testWidgets('chưa nhập gì thì quay lại không hỏi', (tester) async {
    await openFromList(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(AddOrderPage), findsNothing);
  });
}
