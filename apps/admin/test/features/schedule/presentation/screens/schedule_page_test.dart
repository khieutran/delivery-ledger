import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/schedule/data/schedule_repository.dart';
import 'package:so_giao_hang_admin/features/schedule/presentation/screens/schedule_page.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../data/schedule_repository_test.dart' show managerWeekJson;

class _FakeRepository implements ScheduleRepository {
  final calls = <String>[];
  ManagerWeek current = ManagerWeek.fromJson(managerWeekJson());
  ApiException? saveError;

  @override
  Future<ManagerWeek> week(String weekStart) async {
    calls.add('week $weekStart');
    return weekStart == '2026-11-16' ? current : ManagerWeek.fromJson(managerWeekJson(weekStart: weekStart));
  }

  @override
  Future<ManagerWeek> saveDay(
    String userId,
    String date, {
    required bool morning,
    required bool afternoon,
    required String note,
  }) async {
    calls.add('save $userId $date $morning $afternoon $note');
    if (saveError != null) throw saveError!;
    return current;
  }

  @override
  Future<ManagerWeek> fill(String userId, String weekStart) async {
    calls.add('fill $userId $weekStart');
    return current = ManagerWeek.fromJson(managerWeekJson(chiRegistered: true));
  }
}

void main() {
  late _FakeRepository repository;

  Future<void> show(WidgetTester tester, {double textScale = 1}) async {
    tester.view.physicalSize = const Size(1280 - 252, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        // Thứ Tư 18/11/2026 09:00 giờ Việt Nam.
        home: Scaffold(
          body: SchedulePage(repository: repository, now: () => DateTime.utc(2026, 11, 18, 2)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() => repository = _FakeRepository());

  testWidgets('mở tuần hiện tại, chọn hôm nay; hàng 7 ngày có số người, 0 tô đỏ; người chưa đăng ký', (tester) async {
    await show(tester);
    expect(repository.calls.first, 'week 2026-11-16');
    expect(find.text('Tuần 16/11–22/11'), findsOneWidget);
    expect(find.text('Chưa đăng ký tuần này: Nhân Viên Mẫu Chi'), findsOneWidget);
    final tuesday = find.byKey(const Key('schedule-day-2026-11-17'));
    expect(find.descendant(of: tuesday, matching: find.text('1')), findsNWidgets(2));
    final sunday = find.byKey(const Key('schedule-day-2026-11-22'));
    final zero = tester.widget<Text>(find.descendant(of: sunday, matching: find.text('0')).first);
    expect(zero.style?.color, const Color(0xFFC62828));
    expect(find.text('T4 18/11'), findsWidgets);
  });

  testWidgets('chi tiết ngày: tên người từng ca, ghi chú, nhãn có đơn; người nghỉ; người chưa đăng ký', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('schedule-day-2026-11-17')));
    await tester.pumpAndSettle();
    final detail = find.byKey(const Key('schedule-detail'));
    expect(find.descendant(of: detail, matching: find.text('Nghỉ: Nhân Viên Mẫu Bình · Nghỉ')), findsOneWidget);
    await tester.tap(find.byKey(const Key('schedule-day-2026-11-18')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: detail, matching: find.text('Chiều về trước 17:00')), findsNWidgets(2));
    expect(find.descendant(of: detail, matching: find.text('có đơn DH000160')), findsOneWidget);
    expect(find.descendant(of: detail, matching: find.text('Chưa đăng ký: Nhân Viên Mẫu Chi')), findsOneWidget);
  });

  testWidgets('sửa ca lưu ngay; lỗi SHIFT_HAS_ORDERS hiện dưới bảng; điền nhanh', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('schedule-edit-toggle')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('edit-u-binh-afternoon')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('edit-u-binh-afternoon')));
    await tester.pumpAndSettle();
    expect(repository.calls.last, 'save u-binh 2026-11-18 true false ');
    expect(find.textContaining('nhân viên nhận thông báo'), findsOneWidget);

    repository.saveError = const ApiException(
      'SHIFT_HAS_ORDERS',
      'Ca này đã có đơn, chia lại đơn trước rồi mới bỏ được',
      409,
    );
    await tester.ensureVisible(find.byKey(const Key('edit-u-an-afternoon')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('edit-u-an-afternoon')));
    await tester.pumpAndSettle();
    // Kèm mã đơn đang giữ ca đó (quickstart mục 2 bước 4).
    expect(find.text('Ca này đã có đơn, chia lại đơn trước rồi mới bỏ được: DH000160'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('fill-u-chi')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('fill-u-chi')));
    await tester.pumpAndSettle();
    expect(repository.calls.last, 'fill u-chi 2026-11-16');
    expect(find.text('Mọi người đã đăng ký'), findsOneWidget);
  });

  testWidgets('chuyển tuần', (tester) async {
    await show(tester);
    await tester.tap(find.byTooltip('Tuần sau'));
    await tester.pumpAndSettle();
    expect(repository.calls.last, 'week 2026-11-23');
    expect(find.text('Tuần 23/11–29/11'), findsOneWidget);
  });

  testWidgets('không tràn ở 1280×800, kể cả chữ 1,5 lần và khi mở phần sửa', (tester) async {
    for (final scale in [1.0, 1.5]) {
      await show(tester, textScale: scale);
      await tester.tap(find.byKey(const Key('schedule-edit-toggle')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
