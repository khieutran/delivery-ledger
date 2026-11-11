import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

const _json = {
  'id': 'u1',
  'fullName': 'Nhân Viên Mẫu',
  'phone': '0900000002',
  'role': 'COURIER',
  'isActive': true,
  'mustChangePassword': false,
};
final _user = AuthUser.fromJson(_json);

class _Store implements SessionStore {
  _Store([this.value]);
  StoredSession? value;
  @override
  Future<StoredSession?> read() async => value;
  @override
  Future<void> write(StoredSession session) async => value = session;
  @override
  Future<void> clear() async => value = null;
}

class _Api implements ApiClient {
  bool temporary = false;
  bool expired = false;
  Completer<void>? hold;
  @override
  void Function()? onUnauthorized;
  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    if (path == '/auth/login' && hold != null) await hold!.future;
    if (expired) throw const ApiException('UNAUTHENTICATED', 'Hết phiên', 401);
    final user = {..._json, 'mustChangePassword': temporary};
    return path == '/auth/login' ? {'token': 'new', 'user': user} : user;
  }
}

const _home = Key('home');
final _start = find.byKey(const Key('intro-start'));

void main() {
  late _Api api;

  setUp(() => api = _Api());

  Future<SessionController> show(
    WidgetTester tester, {
    StoredSession? stored,
    bool reduceMotion = false,
    Size size = const Size(390, 844),
    double textScale = 1,
    Future<void> Function()? prepare,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = SessionController(api: api, store: _Store(stored), app: 'COURIER_APP');
    await controller.start();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: reduceMotion,
              textScaler: TextScaler.linear(textScale),
            ),
            child: SessionGate(
              controller: controller,
              title: 'Sổ Giao Hàng',
              signedIn: (_) => const Scaffold(body: Text('màn chính', key: _home)),
              prepare: prepare,
            ),
          ),
        ),
      ),
    );
    return controller;
  }

  Future<void> openForm(WidgetTester tester) async {
    await tester.pumpAndSettle();
    await tester.tap(_start);
    await tester.pumpAndSettle();
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.enterText(find.byKey(const Key('login-phone')), '0900000002');
    await tester.enterText(find.byKey(const Key('login-password')), 'SoGiaoHang@2026');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pump();
  }

  testWidgets('nút Đăng nhập chỉ hiện sau khi xe vào giữa, dưới 2,5 giây', (tester) async {
    await show(tester);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('intro-bike')), findsOneWidget);
    expect(_start.hitTestable(), findsNothing);
    await tester.pump(const Duration(milliseconds: 2200));
    await tester.pump(const Duration(milliseconds: 1));
    expect(_start.hitTestable(), findsOneWidget);
    expect(find.text('SỔ'), findsOneWidget);
    expect(find.text('GIAO'), findsOneWidget);
    expect(find.text('HÀNG'), findsOneWidget);
    expect(find.text('© 2026 - kiotrandev'), findsOneWidget);
  });

  testWidgets('bấm Đăng nhập thì form bật lên, chưa bấm thì chưa có', (tester) async {
    await show(tester);
    await tester.pumpAndSettle();
    expect(find.byType(LoginForm), findsNothing);
    await tester.tap(_start);
    await tester.pumpAndSettle();
    expect(find.byType(LoginForm), findsOneWidget);
  });

  testWidgets('bấm ra ngoài thì form đóng', (tester) async {
    await show(tester);
    await openForm(tester);
    await tester.tapAt(const Offset(195, 40));
    await tester.pumpAndSettle();
    expect(find.byType(LoginForm), findsNothing);
    expect(_start.hitTestable(), findsOneWidget);
  });

  testWidgets('phím Back thì form đóng', (tester) async {
    await show(tester);
    await openForm(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(LoginForm), findsNothing);
  });

  testWidgets('đăng nhập xong thì vào màn chính dưới 2,5 giây, màn chính không bấm nhầm được', (tester) async {
    await show(tester);
    await openForm(tester);
    await submit(tester);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(_home).hitTestable(), findsNothing);
    for (var elapsed = 500; elapsed < 2500; elapsed += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byKey(_home).hitTestable(), findsOneWidget);
    expect(find.byKey(const Key('intro-scene')), findsNothing);
  });

  testWidgets('màn hình xé thành nhiều mảnh, các mảnh rời đi so le', (tester) async {
    await show(tester);
    await openForm(tester);
    await submit(tester);
    final pieces = find.byKey(const Key('intro-tear-piece'));
    var sawPieces = false;
    var sawStagger = false;
    for (var i = 0; i < 80 && !sawStagger; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (pieces.evaluate().isEmpty) continue;
      sawPieces = true;
      expect(pieces.evaluate().length, greaterThan(6));
      final shifts = tester
          .widgetList<Transform>(pieces)
          .map((piece) => piece.transform.getTranslation().y.abs().round())
          .toSet();
      sawStagger = shifts.length > 3;
    }
    expect(sawPieces, isTrue);
    expect(sawStagger, isTrue);
    await tester.pumpAndSettle();
    expect(pieces, findsNothing);
  });

  testWidgets('đang có phiên thì không hiện nút, tự vào màn chính', (tester) async {
    await show(tester, stored: StoredSession(token: 't', user: _user));
    await tester.pump(const Duration(milliseconds: 300));
    expect(_start.hitTestable(), findsNothing);
    await tester.pumpAndSettle();
    expect(find.byKey(_home).hitTestable(), findsOneWidget);
  });

  testWidgets('đăng xuất thì về màn mở đầu, không tự mở form', (tester) async {
    final controller = await show(tester, stored: StoredSession(token: 't', user: _user));
    await tester.pumpAndSettle();
    await controller.logout();
    await tester.pumpAndSettle();
    expect(find.byKey(_home), findsNothing);
    expect(_start.hitTestable(), findsOneWidget);
    expect(find.byType(LoginForm), findsNothing);
  });

  testWidgets('phiên hết hạn thì form tự mở kèm lời giải thích', (tester) async {
    final controller = await show(tester, stored: StoredSession(token: 't', user: _user));
    await tester.pumpAndSettle();
    api.expired = true;
    await controller.refresh();
    await tester.pumpAndSettle();
    expect(find.byType(LoginForm), findsOneWidget);
    expect(find.text('Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại'), findsOneWidget);
  });

  testWidgets('mật khẩu tạm thì mở ra màn đổi mật khẩu', (tester) async {
    api.temporary = true;
    await show(tester);
    await openForm(tester);
    await submit(tester);
    await tester.pumpAndSettle();
    expect(find.byType(ChangePasswordScreen).hitTestable(), findsOneWidget);
    expect(find.byKey(_home), findsNothing);
  });

  testWidgets('tắt hoạt ảnh thì nút hiện ngay và vào thẳng màn chính', (tester) async {
    await show(tester, reduceMotion: true);
    await tester.pump();
    await tester.pump();
    expect(_start.hitTestable(), findsOneWidget);
    await tester.tap(_start);
    await tester.pump();
    await tester.pump();
    await submit(tester);
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(find.byKey(_home).hitTestable(), findsOneWidget);
  });

  testWidgets('màn rộng mở form dạng thẻ giữa màn hình', (tester) async {
    await show(tester, size: const Size(1440, 900));
    await openForm(tester);
    final center = tester.getCenter(find.byType(LoginForm));
    expect((center.dx - 720).abs(), lessThan(4));
    expect((center.dy - 450).abs(), lessThan(40));
  });

  for (final (name, size) in [
    ('điện thoại nhỏ', const Size(320, 568)),
    ('điện thoại thường', const Size(390, 844)),
    ('máy tính', const Size(1440, 900)),
  ]) {
    testWidgets('$name với chữ 1,5 lần không tràn, cả khi mở form', (tester) async {
      await show(tester, size: size, textScale: 1.5);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(_start);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(LoginForm), findsOneWidget);
    });
  }

  group('đóng form, vòng tải, chờ tải sẵn (specs/010 R1, R2)', () {
    final loading = find.byKey(const Key('intro-loading'));

    testWidgets('bấm Đăng nhập thì form trượt xuống ngay và có vòng tải', (tester) async {
      api.hold = Completer<void>();
      await show(tester);
      await openForm(tester);
      await submit(tester);
      await tester.pump(const Duration(milliseconds: 100));
      expect(loading, findsOneWidget);
      expect(find.text('Đang vào…'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('login-submit')).hitTestable(), findsNothing);
      api.hold!.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(_home).hitTestable(), findsOneWidget);
    });

    testWidgets('sai mật khẩu thì form trượt lên lại, mất vòng tải, báo lỗi', (tester) async {
      api.hold = Completer<void>();
      api.expired = true;
      await show(tester);
      await openForm(tester);
      await submit(tester);
      await tester.pump(const Duration(milliseconds: 400));
      api.hold!.complete();
      await tester.pumpAndSettle();
      expect(loading, findsNothing);
      expect(find.byKey(const Key('login-submit')).hitTestable(), findsOneWidget);
      expect(find.text('Hết phiên'), findsOneWidget);
    });

    testWidgets('đăng nhập đúng nhưng chưa tải sẵn xong thì giữ vòng tải, chưa xé màn', (tester) async {
      final ready = Completer<void>();
      await show(tester, prepare: () => ready.future);
      await openForm(tester);
      await submit(tester);
      await tester.pump(const Duration(seconds: 3));
      expect(loading, findsOneWidget);
      expect(find.byKey(const Key('intro-tear-piece')), findsNothing);
      expect(find.byKey(_home), findsNothing);
      ready.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(_home).hitTestable(), findsOneWidget);
      expect(loading, findsNothing);
    });

    testWidgets('mở app còn phiên, tải sẵn xong trước khi xe vào giữa thì không thấy vòng tải', (tester) async {
      await show(
        tester,
        stored: StoredSession(token: 't', user: _user),
        prepare: () async {},
      );
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        expect(loading, findsNothing);
      }
      await tester.pumpAndSettle();
      expect(find.byKey(_home).hitTestable(), findsOneWidget);
    });

    testWidgets('tắt hoạt ảnh: tải sẵn xong thì vào thẳng', (tester) async {
      await show(
        tester,
        reduceMotion: true,
        stored: StoredSession(token: 't', user: _user),
        prepare: () async {},
      );
      await tester.pump();
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(find.byKey(_home).hitTestable(), findsOneWidget);
    });
  });
}
