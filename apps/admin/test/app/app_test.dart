import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/app/admin_shell.dart';
import 'package:so_giao_hang_admin/app/app.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';
import '../features/schedule/data/schedule_repository_test.dart' show managerWeekJson;

const _admin = AuthUser(
  id: 'a1',
  fullName: 'Quản Lý Mẫu',
  phone: '0900000001',
  role: 'ADMIN',
  mustChangePassword: false,
);

class _Store implements SessionStore {
  StoredSession? value = const StoredSession(token: 't', user: _admin);
  @override
  Future<StoredSession?> read() async => value;
  @override
  Future<void> write(StoredSession session) async => value = session;
  @override
  Future<void> clear() async => value = null;
}

class _Api implements ApiClient {
  @override
  void Function()? onUnauthorized;
  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    if (path == '/me') return {..._admin.toJson(), 'isActive': true};
    if (path == '/settings') return {'name': '', 'address': '', 'nearMinutes': 60, 'updatedAt': null, 'updatedBy': null};
    if (path.startsWith('/schedules')) return managerWeekJson();
    if (path.startsWith('/orders/assignees')) return <dynamic>[];
    if (path.startsWith('/orders')) return {'items': <dynamic>[], 'total': 0, 'districtCounts': <String, dynamic>{}};
    return <dynamic>[];
  }
}

void main() {
  testWidgets('đăng nhập rồi thấy khung quản lý với bốn mục, đăng xuất về màn đăng nhập', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final session = SessionController(api: _Api(), store: _Store(), app: 'ADMIN_WEB');
    await session.start();
    await tester.pumpWidget(
      AdminApp(
        session: session,
        api: _Api(),
        check: () async => const HealthResult(HealthState.connected, version: '0.1.0'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AdminShell), findsOneWidget);
    expect(find.text('Quản Lý Mẫu'), findsOneWidget);
    for (final label in ['Đơn hàng', 'Bảng giá', 'Thông báo', 'Lịch làm việc', 'Nhân viên', 'Đối soát', 'Cài đặt']) {
      expect(find.text(label), findsWidgets);
    }

    await tester.tap(find.text('Cài đặt').first);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings-near')), findsOneWidget);

    await tester.tap(find.byTooltip('Đăng xuất'));
    await tester.pumpAndSettle();
    expect(find.byType(AdminShell), findsNothing);
    expect(find.byType(LoginForm), findsOneWidget);
  });
}
