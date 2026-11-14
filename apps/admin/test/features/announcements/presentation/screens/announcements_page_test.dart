import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/announcements/data/announcements_repository.dart';
import 'package:so_giao_hang_admin/features/announcements/presentation/screens/announcements_page.dart';

class _FakeRepository implements AnnouncementsRepository {
  final calls = <String>[];
  List<Announcement> items = [
    Announcement(
      id: 'a1',
      title: 'Từ 20/11 nhận hàng lúc 7:00',
      body: 'Kho mở cửa lúc 7:00 thay vì 7:30.',
      // 08:30 giờ Việt Nam.
      createdAt: DateTime.utc(2026, 11, 14, 1, 30),
      editedAt: DateTime.utc(2026, 11, 15, 2),
    ),
  ];

  @override
  Future<List<Announcement>> list() async => items;

  @override
  Future<Announcement> create(String title, String body) async {
    calls.add('create $title|$body');
    final created = Announcement(id: 'a9', title: title, body: body, createdAt: DateTime.utc(2026, 11, 16, 3));
    items = [created, ...items];
    return created;
  }

  @override
  Future<void> update(String id, {String? title, String? body}) async => calls.add('update $id $title|$body');

  @override
  Future<void> remove(String id) async {
    calls.add('remove $id');
    items = items.where((item) => item.id != id).toList();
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
        home: Scaffold(body: AnnouncementsPage(repository: repository)),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() => repository = _FakeRepository());

  testWidgets('đếm ký tự; thiếu tiêu đề hoặc nội dung thì không gửi', (tester) async {
    await show(tester);
    expect(find.text('0/120'), findsOneWidget);
    expect(find.text('0/2000'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('ann-title')), 'Họp đầu tháng');
    await tester.pump();
    expect(find.text('13/120'), findsOneWidget);
    await tester.tap(find.byKey(const Key('ann-post')));
    await tester.pumpAndSettle();
    expect(repository.calls, isEmpty);
    expect(find.text('Cần nhập tiêu đề và nội dung'), findsOneWidget);
  });

  testWidgets('đăng xong thông báo hiện trong danh sách, form trống lại', (tester) async {
    await show(tester);
    await tester.enterText(find.byKey(const Key('ann-title')), '  Họp đầu tháng ');
    await tester.enterText(find.byKey(const Key('ann-body')), 'Thứ Hai 1/12 lúc 7:00 tại kho.');
    await tester.tap(find.byKey(const Key('ann-post')));
    await tester.pumpAndSettle();
    expect(repository.calls, ['create Họp đầu tháng|Thứ Hai 1/12 lúc 7:00 tại kho.']);
    expect(find.byKey(const Key('ann-row-a9')), findsOneWidget);
    expect(find.text('0/120'), findsOneWidget);
    expect(find.text('Đã đăng · đã gửi thông báo đến nhân viên'), findsOneWidget);
  });

  testWidgets('dòng đã đăng ghi giờ Việt Nam và ngày sửa; Sửa lưu lại', (tester) async {
    await show(tester);
    expect(find.text('Đăng 14/11/2026 08:30 · sửa 15/11/2026'), findsOneWidget);
    await tester.tap(find.byKey(const Key('ann-edit-a1')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('ann-edit-body')), 'Kho mở cửa lúc 6:45.');
    await tester.tap(find.byKey(const Key('ann-edit-save')));
    await tester.pumpAndSettle();
    expect(repository.calls, ['update a1 Từ 20/11 nhận hàng lúc 7:00|Kho mở cửa lúc 6:45.']);
  });

  testWidgets('Gỡ phải hỏi lại', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('ann-remove-a1')));
    await tester.pumpAndSettle();
    expect(find.text('Gỡ thông báo?'), findsOneWidget);
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(repository.calls, isEmpty);
    await tester.tap(find.byKey(const Key('ann-remove-a1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ann-remove-confirm')));
    await tester.pumpAndSettle();
    expect(repository.calls, ['remove a1']);
    expect(find.text('Chưa có thông báo nào'), findsOneWidget);
  });

  testWidgets('không tràn ở 1280×800, kể cả chữ 1,5 lần', (tester) async {
    for (final scale in [1.0, 1.5]) {
      await show(tester, textScale: scale);
      expect(tester.takeException(), isNull);
    }
  });
}
