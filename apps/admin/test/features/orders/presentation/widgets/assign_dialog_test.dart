import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/orders/data/assignment_repository.dart';
import 'package:so_giao_hang_admin/features/orders/presentation/widgets/assign_dialog.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../support/fake_orders.dart';

void main() {
  late FakeAssignment assignment;
  AssignResult? result;

  Future<void> open(WidgetTester tester, {List<DateTime>? dates, DateTime? today}) async {
    result = null;
    final orders = [
      for (final (index, date) in (dates ?? [DateTime(2026, 11, 12), DateTime(2026, 11, 12)]).indexed)
        sampleOrder(id: 'o$index', date: date),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () async => result = await showAssignDialog(
                  context,
                  repository: assignment,
                  orders: orders,
                  today: today ?? DateTime(2026, 11, 8),
                ),
                child: const Text('mở'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('mở'));
    await tester.pumpAndSettle();
  }

  setUp(() => assignment = FakeAssignment());

  testWidgets('liệt kê nhân viên đang hoạt động kèm số đơn trong các ngày đã chọn', (tester) async {
    await open(tester, dates: [DateTime(2026, 11, 12), DateTime(2026, 11, 13)]);
    expect(find.text('Chia 2 đơn cho'), findsOneWidget);
    expect(find.text('Lê Thị Lan'), findsOneWidget);
    expect(find.text('3 đơn trong ngày đã chọn'), findsOneWidget);
    expect(find.text('Chưa có đơn trong ngày đã chọn'), findsOneWidget);
    expect(assignment.assigneeDates.single, [DateTime(2026, 11, 12), DateTime(2026, 11, 13)]);
  });

  testWidgets('phải chọn người rồi mới chia được, chia xong trả kết quả', (tester) async {
    await open(tester);
    final confirm = find.byKey(const Key('assign-confirm'));
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    await tester.tap(find.text('Trần Văn Minh'));
    await tester.pump();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(assignment.assigned.single.to, 'c2');
    expect(assignment.assigned.single.ids, ['o0', 'o1']);
    expect(result?.assigned, ['o0', 'o1']);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('đơn có ngày đã qua thì hiện cảnh báo', (tester) async {
    await open(tester, dates: [DateTime(2026, 11, 5)]);
    expect(find.textContaining('ngày đã qua'), findsOneWidget);
  });

  testWidgets('không có nhân viên đang hoạt động thì nói rõ', (tester) async {
    assignment.people = [];
    await open(tester);
    expect(find.textContaining('Chưa có nhân viên đang hoạt động'), findsOneWidget);
  });

  testWidgets('lỗi khi chia thì báo trong hộp và giữ lựa chọn', (tester) async {
    await open(tester);
    await tester.tap(find.text('Lê Thị Lan'));
    await tester.pump();
    assignment.failure = const ApiException('ASSIGNEE_INVALID', 'Nhân viên đã bị khóa', 400);
    await tester.tap(find.byKey(const Key('assign-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Nhân viên đã bị khóa'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  group('nhãn lịch (specs/014 US3)', () {
    const ok = AssigneeSchedule(state: ScheduleState.ok, missing: []);
    const missing = AssigneeSchedule(state: ScheduleState.missing, missing: [(date: '2026-11-12', shift: 'AFTERNOON')]);
    const unregistered = AssigneeSchedule(
      state: ScheduleState.unregistered,
      missing: [(date: '2026-11-12', shift: 'MORNING')],
    );
    final people = [
      const Assignee(id: 'c3', fullName: 'Phạm Thu Hà', phone: '0900000203', orderCount: 0, schedule: unregistered),
      const Assignee(id: 'c2', fullName: 'Trần Văn Minh', phone: '0900000202', orderCount: 0, schedule: missing),
      const Assignee(id: 'c1', fullName: 'Lê Thị Lan', phone: '0900000201', orderCount: 3, schedule: ok),
    ];

    testWidgets('hỏi kèm mã đơn; dòng ca của đơn; nhãn và lý do; người có lịch đứng đầu', (tester) async {
      assignment.people = people;
      await open(tester);
      expect(assignment.assigneeOrderIds.single, ['o0', 'o1']);
      expect(find.text('12/11 Ca sáng'), findsOneWidget);
      expect(find.text('Có lịch'), findsOneWidget);
      expect(find.text('Thiếu lịch'), findsOneWidget);
      expect(find.text('Chưa đăng ký tuần này'), findsOneWidget);
      expect(find.text('Không đăng ký ca chiều 12/11'), findsOneWidget);
      expect(find.text('Sửa lịch ở mục Lịch làm việc để chia'), findsOneWidget);
      expect(find.text('3 đơn trong ngày đã chọn'), findsOneWidget);
      expect(find.textContaining('Người không có lịch đúng ca không chọn được'), findsOneWidget);
      final lan = tester.getTopLeft(find.text('Lê Thị Lan')).dy;
      expect(lan, lessThan(tester.getTopLeft(find.text('Trần Văn Minh')).dy));
      expect(lan, lessThan(tester.getTopLeft(find.text('Phạm Thu Hà')).dy));
    });

    testWidgets('người không có lịch đúng ca không chọn được', (tester) async {
      assignment.people = people;
      await open(tester);
      await tester.tap(find.text('Trần Văn Minh'));
      await tester.pump();
      final confirm = find.byKey(const Key('assign-confirm'));
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      await tester.tap(find.text('Lê Thị Lan'));
      await tester.pump();
      expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
    });

    testWidgets('máy chủ báo SCHEDULE_CONFLICT thì hiện lỗi, bỏ chọn và tải lại danh sách', (tester) async {
      assignment.people = people;
      await open(tester);
      await tester.tap(find.text('Lê Thị Lan'));
      await tester.pump();
      assignment.assignFailure = const ApiException(
        'SCHEDULE_CONFLICT',
        'Lê Thị Lan không đăng ký ca của 1 đơn: DH000001 (ca sáng 12/11). Sửa lịch ở mục Lịch làm việc trước.',
        409,
      );
      await tester.tap(find.byKey(const Key('assign-confirm')));
      await tester.pumpAndSettle();
      expect(find.textContaining('không đăng ký ca của 1 đơn'), findsOneWidget);
      expect(assignment.assigneeDates, hasLength(2));
      expect(tester.widget<FilledButton>(find.byKey(const Key('assign-confirm'))).onPressed, isNull);
      expect(find.byType(AlertDialog), findsOneWidget);
    });
  });
}
