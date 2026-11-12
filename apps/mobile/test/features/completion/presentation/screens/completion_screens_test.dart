import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/assigned_orders/data/courier_order.dart';
import 'package:so_giao_hang/features/assigned_orders/data/photo_taker.dart';
import 'package:so_giao_hang/features/completion/data/completion_draft.dart';
import 'package:so_giao_hang/features/completion/data/completion_queue.dart';
import 'package:so_giao_hang/features/completion/presentation/controllers/completion_controller.dart';
import 'package:so_giao_hang/features/completion/presentation/screens/payment_screen.dart';
import 'package:so_giao_hang/features/completion/presentation/screens/report_photos_screen.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../support/run_fakes.dart';

CourierOrder order({int price = 1500000, int deposit = 500000}) => CourierOrder.fromJson({
  'id': 'o1',
  'code': 'DH000123',
  'status': 'ARRIVED',
  'customerName': 'chị Mai',
  'address': '12 Lê Lợi',
  'district': 'Quận 1',
  'ceremonyDate': '2026-11-11',
  'ceremonyTime': '09:00',
  'priceVnd': price,
  'depositVnd': deposit,
  'dueVnd': price - deposit,
});

class AccountApi extends RecordingApi {
  Map<String, dynamic>? account = {
    'bankBin': '970436',
    'bankName': 'Vietcombank',
    'bankAccount': '0123456789',
    'bankAccountName': 'CONG TY MAU',
  };

  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    if (path == '/me/payment-account') {
      if (offline) throw const ConnectionException();
      return account;
    }
    return super.request(method, path, token: token, body: body);
  }
}

void main() {
  late Directory directory;
  late FakeCamera camera;
  late AccountApi api;
  late CompletionController controller;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('completion_screens_test');
    Hive.init(directory.path);
    camera = FakeCamera()..next = TakenPhoto(bytes: tinyJpeg, takenAt: DateTime.utc(2026, 11, 11, 3), lat: 10.7, lng: 106.7);
    api = AccountApi()..offline = true;
    final drafts = CompletionDraftStore(await Hive.openBox<dynamic>('completion_drafts', bytes: Uint8List(0)));
    final queue = CompletionQueue(api: api, box: await Hive.openBox<dynamic>('completion_ops', bytes: Uint8List(0)), token: () => 't');
    controller = CompletionController(drafts: drafts, queue: queue, camera: camera, api: api, token: () => 't');
  });
  tearDown(() async {
    controller.queue.dispose();
    await Hive.close();
    await directory.delete(recursive: true);
  });

  Future<void> show(WidgetTester tester, Widget screen, {Size size = const Size(390, 900), double scale = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
          child: screen,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> shoot(WidgetTester tester, String slot) async {
    await tester.tap(find.byKey(Key('photo-slot-$slot')));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
  }

  group('màn Ảnh báo cáo', () {
    testWidgets('ba ô bắt buộc có nhãn và hai ô thêm; chưa đủ thì ghi còn thiếu, nút Tiếp tắt', (tester) async {
      await show(tester, ReportPhotosScreen(controller: controller, order: order()));
      for (final slot in ['before', 'after', 'overview', 'extra1', 'extra2']) {
        expect(find.byKey(Key('photo-slot-$slot')), findsOneWidget);
      }
      expect(find.text('Ảnh trước'), findsOneWidget);
      expect(find.text('Ảnh sau'), findsOneWidget);
      expect(find.text('Ảnh toàn cảnh'), findsOneWidget);
      expect(find.text('Còn thiếu: Ảnh trước, Ảnh sau, Ảnh toàn cảnh'), findsOneWidget);
      expect(tester.widget<FilledButton>(find.byKey(const Key('photos-next'))).onPressed, isNull);

      await shoot(tester, 'before');
      expect(find.text('Còn thiếu: Ảnh sau, Ảnh toàn cảnh'), findsOneWidget);
      await shoot(tester, 'after');
      await shoot(tester, 'overview');
      expect(find.byKey(const Key('photos-missing')), findsNothing);
      expect(tester.widget<FilledButton>(find.byKey(const Key('photos-next'))).onPressed, isNotNull);
      expect(controller.draftOf('o1').reportReady, isTrue);
    });

    testWidgets('tắt máy ảnh không chụp thì ô vẫn trống; chụp lại thay ảnh cũ', (tester) async {
      await show(tester, ReportPhotosScreen(controller: controller, order: order()));
      camera.next = null;
      await shoot(tester, 'before');
      expect(controller.draftOf('o1').photos, isEmpty);
      camera.next = TakenPhoto(bytes: tinyJpeg, takenAt: DateTime.utc(2026, 11, 11, 3));
      await shoot(tester, 'before');
      final first = controller.draftOf('o1').photos[PhotoSlot.before]!.id;
      await shoot(tester, 'before');
      expect(controller.draftOf('o1').photos[PhotoSlot.before]!.id, isNot(first));
    });

    testWidgets('màn 320 điểm chữ 1,5 lần không tràn', (tester) async {
      await show(tester, ReportPhotosScreen(controller: controller, order: order()), size: const Size(320, 640), scale: 1.5);
      expect(tester.takeException(), isNull);
    });
  });

  group('màn Thanh toán', () {
    /// Tải sẵn tài khoản nhận tiền (ghi Hive chạy ngoài đồng hồ giả), rồi mở màn khi mất mạng để màn dùng bản đã lưu.
    Future<void> showPayment(WidgetTester tester, {CourierOrder? item}) async {
      api.offline = false;
      await tester.runAsync(controller.loadAccount);
      api.offline = true;
      await show(tester, PaymentScreen(controller: controller, order: item ?? order()));
    }

    testWidgets('hiện giá, cọc, còn phải thu; tiền mặt điền sẵn; xác nhận hỏi lại rồi đưa vào hàng chờ', (tester) async {
      await showPayment(tester);
      expect(find.text('1.500.000đ'), findsOneWidget);
      expect(find.text('500.000đ'), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('due-amount')), matching: find.text('1.000.000đ')), findsOneWidget);
      expect(find.byKey(const Key('pay-none')), findsNothing);
      await tester.tap(find.byKey(const Key('pay-cash')));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(find.byKey(const Key('cash-amount'))).controller!.text, '1.000.000');
      await tester.tap(find.byKey(const Key('complete-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('Xác nhận hoàn thành đơn DH000123?'), findsOneWidget);
      await tester.tap(find.text('Hoàn thành'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();
      expect(controller.queue.hasPending('o1') || api.calls.contains('POST /me/orders/o1/complete'), isTrue);
      expect(controller.draftOf('o1').photos, isEmpty, reason: 'bản nháp chuyển vào hàng chờ');
      expect(find.textContaining('tip', findRichText: true), findsNothing);
      controller.queue.dispose(); // hẹn thử lại 30 giây vì đang mất mạng
    });

    testWidgets('tiền mặt khác số còn phải thu thì bắt ghi lý do', (tester) async {
      await showPayment(tester);
      await tester.tap(find.byKey(const Key('pay-cash')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('cash-amount')), '950000');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cash-note')), findsOneWidget);
      expect(tester.widget<FilledButton>(find.byKey(const Key('complete-confirm'))).onPressed, isNull);
      await tester.enterText(find.byKey(const Key('cash-note')), 'Khách trả thiếu');
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(find.byKey(const Key('complete-confirm'))).onPressed, isNotNull);
    });

    testWidgets('chuyển khoản hiện VietQR đúng số tiền, nội dung là mã đơn, bắt chụp ảnh chuyển khoản', (tester) async {
      await showPayment(tester);
      await tester.tap(find.byKey(const Key('pay-transfer')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('vietqr')), findsOneWidget);
      expect(find.text('Vietcombank'), findsOneWidget);
      expect(find.text('DH000123'), findsOneWidget);
      final confirm = find.byKey(const Key('complete-confirm'));
      await tester.scrollUntilVisible(confirm, 200, scrollable: find.byType(Scrollable).first);
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      await tester.ensureVisible(find.byKey(const Key('photo-slot-transfer')));
      await shoot(tester, 'transfer');
      await tester.scrollUntilVisible(confirm, 200, scrollable: find.byType(Scrollable).first);
      expect(tester.widget<FilledButton>(find.byKey(const Key('complete-confirm'))).onPressed, isNotNull);
    });

    testWidgets('chưa cài tài khoản nhận tiền thì tắt Chuyển khoản kèm lý do', (tester) async {
      api.account = null;
      await showPayment(tester);
      expect(find.text('Công ty chưa cài tài khoản nhận tiền'), findsOneWidget);
      await tester.tap(find.byKey(const Key('pay-transfer')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('vietqr')), findsNothing);
    });

    testWidgets('đã trả đủ (còn phải thu 0) thì chỉ có Không thu thêm', (tester) async {
      await showPayment(tester, item: order(price: 800000, deposit: 800000));
      expect(find.byKey(const Key('pay-none')), findsOneWidget);
      expect(find.byKey(const Key('pay-cash')), findsNothing);
      expect(find.byKey(const Key('pay-transfer')), findsNothing);
      expect(tester.widget<FilledButton>(find.byKey(const Key('complete-confirm'))).onPressed, isNotNull);
    });

    testWidgets('màn 320 điểm chữ 1,5 lần không tràn khi mở chuyển khoản', (tester) async {
      api.offline = false;
      await tester.runAsync(controller.loadAccount);
      api.offline = true;
      await show(tester, PaymentScreen(controller: controller, order: order()), size: const Size(320, 640), scale: 1.5);
      await tester.tap(find.byKey(const Key('pay-transfer')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
