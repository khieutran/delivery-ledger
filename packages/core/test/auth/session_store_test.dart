import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_core/src/auth/session_store.dart';

void main() {
  const user = AuthUser(
    id: 'u1',
    fullName: 'Nhân Viên Mẫu',
    phone: '0900000002',
    role: 'COURIER',
    mustChangePassword: false,
  );

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('chưa có dữ liệu thì trả rỗng', () async {
    expect(await SecureSessionStore().read(), isNull);
  });

  test('lưu rồi đọc lại đúng mã phiên và hồ sơ', () async {
    final store = SecureSessionStore();
    await store.write(const StoredSession(token: 'fake-token', user: user));
    final stored = await store.read();
    expect(stored?.token, 'fake-token');
    expect(stored?.user.fullName, 'Nhân Viên Mẫu');
    expect(stored?.user.mustChangePassword, isFalse);
  });

  test('xóa thì không còn dữ liệu', () async {
    final store = SecureSessionStore();
    await store.write(const StoredSession(token: 'fake-token', user: user));
    await store.clear();
    expect(await store.read(), isNull);
  });

  test('dữ liệu hỏng được coi như chưa đăng nhập', () async {
    FlutterSecureStorage.setMockInitialValues({'session': 'not-json'});
    expect(await SecureSessionStore().read(), isNull);
  });
}
