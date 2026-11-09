import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/staff/data/staff_repository.dart';
import 'package:so_giao_hang_admin/features/staff/presentation/screens/staff_page.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

const member = StaffMember(id: 's1', fullName: 'Nhân Viên Mẫu', phone: '0900000002', isActive: true);

class FakeRepository implements StaffRepository {
  List<StaffMember> members = [member];
  Object? createError;
  final calls = <String>[];

  @override
  Future<List<StaffMember>> list() async => members;

  @override
  Future<CreatedStaff> create(String fullName, String phone) async {
    calls.add('create $fullName $phone');
    final error = createError;
    if (error != null) throw error;
    final created = StaffMember(id: 's2', fullName: fullName, phone: phone, isActive: true);
    members = [...members, created];
    return CreatedStaff(member: created, temporaryPassword: 'Temp12345abc');
  }

  @override
  Future<void> update(String id, String fullName, String phone) async {
    calls.add('update $id $fullName $phone');
  }

  @override
  Future<void> lock(String id) async => calls.add('lock $id');

  @override
  Future<void> unlock(String id) async => calls.add('unlock $id');

  @override
  Future<String> resetPassword(String id) async {
    calls.add('reset $id');
    return 'Reset12345ab';
  }
}

void main() {
  late FakeRepository repository;

  setUp(() => repository = FakeRepository());

  Future<void> open(WidgetTester tester, {Size size = const Size(1280, 900), double textScale = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: StaffPage(repository: repository),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> submitNew(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('staff-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('staff-name')), 'Người Mới');
    await tester.enterText(find.byKey(const Key('staff-phone')), '0900000003');
    await tester.tap(find.byKey(const Key('staff-save')));
    await tester.pumpAndSettle();
  }

  testWidgets('hiện danh sách nhân viên và trạng thái', (tester) async {
    await open(tester);
    expect(find.text('Nhân Viên Mẫu'), findsOneWidget);
    expect(find.textContaining('0900000002'), findsOneWidget);
    expect(find.textContaining('Đang hoạt động'), findsOneWidget);
  });

  testWidgets('tạo nhân viên rồi hiện mật khẩu tạm một lần', (tester) async {
    await open(tester);
    await submitNew(tester);
    expect(repository.calls, ['create Người Mới 0900000003']);
    expect(find.text('Temp12345abc'), findsOneWidget);

    await tester.tap(find.text('Đã ghi lại'));
    await tester.pumpAndSettle();
    expect(find.text('Temp12345abc'), findsNothing);
    expect(find.text('Người Mới'), findsOneWidget);
  });

  testWidgets('trùng số thì hiện lỗi và giữ form', (tester) async {
    repository.createError = const ApiException('PHONE_TAKEN', 'Số điện thoại đã được dùng', 409);
    await open(tester);
    await submitNew(tester);
    expect(find.text('Số điện thoại đã được dùng'), findsOneWidget);
    expect(find.byKey(const Key('staff-save')), findsOneWidget);
  });

  testWidgets('phải xác nhận trước khi khóa', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('lock-s1')));
    await tester.pumpAndSettle();
    expect(repository.calls, isEmpty);

    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(repository.calls, isEmpty);

    await tester.tap(find.byKey(const Key('lock-s1')));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Khóa')));
    await tester.pumpAndSettle();
    expect(repository.calls, ['lock s1']);
  });

  testWidgets('tài khoản khóa có nút mở khóa', (tester) async {
    repository.members = [const StaffMember(id: 's1', fullName: 'Bị Khóa', phone: '0900000004', isActive: false)];
    await open(tester);
    expect(find.textContaining('Đã khóa'), findsOneWidget);
    await tester.tap(find.byKey(const Key('unlock-s1')));
    await tester.pumpAndSettle();
    expect(repository.calls, ['unlock s1']);
  });

  testWidgets('đặt lại mật khẩu phải xác nhận rồi hiện mật khẩu tạm', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('reset-s1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đặt lại'));
    await tester.pumpAndSettle();
    expect(repository.calls, ['reset s1']);
    expect(find.text('Reset12345ab'), findsOneWidget);
  });

  testWidgets('sửa thông tin nhân viên', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('edit-s1')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('staff-name')), 'Tên Mới');
    await tester.tap(find.byKey(const Key('staff-save')));
    await tester.pumpAndSettle();
    expect(repository.calls, ['update s1 Tên Mới 0900000002']);
  });

  testWidgets('có tiêu đề trang, bảng có tiêu đề cột và nút thao tác có chữ', (tester) async {
    await open(tester);
    expect(find.text('Nhân viên'), findsOneWidget);
    expect(find.text('HỌ TÊN'), findsOneWidget);
    expect(find.text('TRẠNG THÁI'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('edit-s1')), matching: find.text('Sửa')), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(const Key('reset-s1')), matching: find.text('Đặt lại mật khẩu')),
      findsOneWidget,
    );
    expect(find.descendant(of: find.byKey(const Key('lock-s1')), matching: find.text('Khóa')), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('màn hẹp và chữ 1,5 lần không tràn', (tester) async {
    await open(tester, size: const Size(390, 844), textScale: 1.5);
    expect(tester.takeException(), isNull);
    expect(find.text('Nhân Viên Mẫu'), findsOneWidget);
    expect(find.byKey(const Key('lock-s1')), findsOneWidget);
  });

  testWidgets('cùng khuôn màn Đơn hàng: trang đứng yên, chỉ bảng cuộn, chân bảng có số nhân viên', (tester) async {
    repository.members = [
      for (var i = 1; i <= 30; i++)
        StaffMember(
          id: 's$i',
          fullName: 'Người $i',
          phone: '09000001${i.toString().padLeft(2, '0')}',
          isActive: i != 3,
        ),
    ];
    await open(tester);
    expect(find.text('30 nhân viên'), findsOneWidget);
    expect(find.text('29 đang hoạt động'), findsOneWidget);
    final before = tester.getTopLeft(find.byKey(const Key('staff-add')));
    await tester.drag(find.byKey(const Key('staff-scroll')), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(const Key('staff-add'))), before);
    expect(find.text('Người 30'), findsOneWidget);
  });
}
