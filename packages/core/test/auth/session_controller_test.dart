import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_core/src/network/api_client.dart';
import 'package:so_giao_hang_core/src/auth/session_controller.dart';
import 'package:so_giao_hang_core/src/auth/session_store.dart';

const courierJson = {
  'id': 'u1',
  'fullName': 'Nhân Viên Mẫu',
  'phone': '0900000002',
  'role': 'COURIER',
  'isActive': true,
  'mustChangePassword': false,
};
final user = AuthUser.fromJson(courierJson);

class FakeStore implements SessionStore {
  StoredSession? value;
  @override
  Future<StoredSession?> read() async => value;
  @override
  Future<void> write(StoredSession session) async => value = session;
  @override
  Future<void> clear() async => value = null;
}

class FakeApi implements ApiClient {
  final calls = <String>[];
  Object? Function(String method, String path, Object? body)? handler;
  @override
  void Function()? onUnauthorized;

  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    calls.add('$method $path');
    return handler?.call(method, path, body);
  }
}

void main() {
  late FakeApi api;
  late FakeStore store;
  late SessionController controller;

  setUp(() {
    api = FakeApi();
    store = FakeStore();
    controller = SessionController(api: api, store: store, app: 'COURIER_APP');
  });

  test('khởi động không có phiên thì chưa đăng nhập', () async {
    await controller.start();
    expect(controller.status, SessionStatus.signedOut);
    expect(api.calls, isEmpty);
  });

  test('khởi động có phiên hợp lệ thì vào được', () async {
    store.value = StoredSession(token: 't', user: user);
    api.handler = (_, _, _) => courierJson;
    await controller.start();
    expect(controller.status, SessionStatus.signedIn);
    expect(api.calls, ['GET /me']);
  });

  test('đăng nhập lưu phiên và gửi đúng ứng dụng', () async {
    Object? sent;
    api.handler = (_, _, body) {
      sent = body;
      return {'token': 'new-token', 'user': courierJson};
    };
    await controller.login('0900000002', 'SoGiaoHang@2026');
    expect(controller.status, SessionStatus.signedIn);
    expect(store.value?.token, 'new-token');
    expect(sent, {'phone': '0900000002', 'password': 'SoGiaoHang@2026', 'app': 'COURIER_APP'});
  });

  test('mật khẩu tạm chuyển sang trạng thái phải đổi mật khẩu', () async {
    api.handler = (_, _, _) => {
          'token': 'new-token',
          'user': {...courierJson, 'mustChangePassword': true},
        };
    await controller.login('0900000002', 'Temp@12345');
    expect(controller.status, SessionStatus.mustChangePassword);
  });

  test('đăng nhập sai không lưu phiên và ném lỗi cho màn hình', () async {
    api.handler = (_, _, _) => throw const ApiException('INVALID_CREDENTIALS', 'Sai thông tin', 401);
    await expectLater(controller.login('0900000002', 'sai'), throwsA(isA<ApiException>()));
    expect(controller.status, isNot(SessionStatus.signedIn));
    expect(store.value, isNull);
  });

  test('đăng xuất gọi backend và xóa phiên', () async {
    store.value = StoredSession(token: 't', user: user);
    api.handler = (_, path, _) => path == '/me' ? courierJson : null;
    await controller.start();
    await controller.logout();
    expect(api.calls, contains('POST /auth/logout'));
    expect(controller.status, SessionStatus.signedOut);
    expect(store.value, isNull);
  });

  test('đăng xuất vẫn xóa phiên trên máy khi mất mạng', () async {
    store.value = StoredSession(token: 't', user: user);
    api.handler = (_, path, _) {
      if (path == '/me') return courierJson;
      throw const ConnectionException();
    };
    await controller.start();
    await controller.logout();
    expect(controller.status, SessionStatus.signedOut);
    expect(store.value, isNull);
  });

  test('401 khi kiểm tra thì về chưa đăng nhập, có lý do phiên hết hạn', () async {
    store.value = StoredSession(token: 't', user: user);
    api.handler = (_, _, _) => courierJson;
    await controller.start();
    api.handler = (_, _, _) => throw const ApiException('UNAUTHENTICATED', 'Hết phiên', 401);
    await controller.refresh();
    expect(controller.status, SessionStatus.signedOut);
    expect(controller.signedOutReason, SignedOutReason.sessionExpired);
    expect(store.value, isNull);
  });

  test('lỗi mạng khi kiểm tra thì giữ nguyên phiên', () async {
    store.value = StoredSession(token: 't', user: user);
    api.handler = (_, _, _) => throw const ConnectionException();
    await controller.start();
    expect(controller.status, SessionStatus.signedIn);
    expect(controller.user?.fullName, 'Nhân Viên Mẫu');
    expect(store.value, isNotNull);
  });

  test('refresh cập nhật hồ sơ mới từ backend', () async {
    store.value = StoredSession(token: 't', user: user);
    api.handler = (_, _, _) => courierJson;
    await controller.start();
    api.handler = (_, _, _) => {...courierJson, 'fullName': 'Tên Mới'};
    await controller.refresh();
    expect(controller.user?.fullName, 'Tên Mới');
  });

  test('onUnauthorized của API đưa về chưa đăng nhập', () async {
    store.value = StoredSession(token: 't', user: user);
    api.handler = (_, _, _) => courierJson;
    await controller.start();
    api.onUnauthorized?.call();
    await Future<void>.delayed(Duration.zero);
    expect(controller.status, SessionStatus.signedOut);
    expect(controller.signedOutReason, SignedOutReason.sessionExpired);
  });
}
