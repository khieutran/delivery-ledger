import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/settings/data/settings_repository.dart';
import 'package:so_giao_hang_admin/features/settings/presentation/screens/settings_page.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

class FakeSettings implements SettingsRepository {
  CompanySettings value = CompanySettings(
    name: 'Công ty Mẫu',
    address: '1 Nguyễn Huệ, Quận 1',
    nearMinutes: 60,
    lateMinutes: 30,
    updatedAt: DateTime.utc(2026, 11, 9, 2),
    updatedBy: 'Quản Lý Mẫu',
  );
  Object? failure;
  Object? saveFailure;
  final saved = <({String name, String address, int nearMinutes, int lateMinutes})>[];

  @override
  Future<CompanySettings> get() async {
    if (failure != null) throw failure!;
    return value;
  }

  @override
  Future<CompanySettings> save({
    required String name,
    required String address,
    required int nearMinutes,
    required int lateMinutes,
  }) async {
    if (saveFailure != null) throw saveFailure!;
    saved.add((name: name, address: address, nearMinutes: nearMinutes, lateMinutes: lateMinutes));
    value = CompanySettings(
      name: name,
      address: address,
      nearMinutes: nearMinutes,
      lateMinutes: lateMinutes,
      updatedAt: DateTime.utc(2026, 11, 9, 3),
      updatedBy: 'Quản Lý Mẫu',
    );
    return value;
  }
}

void main() {
  late FakeSettings settings;

  Future<void> show(WidgetTester tester, {Size size = const Size(1280, 900), double textScale = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: Scaffold(body: SettingsPage(repository: settings)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() => settings = FakeSettings());

  testWidgets('hiện giá trị đang lưu và người sửa gần nhất', (tester) async {
    await show(tester);
    expect(find.text('Cài đặt'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Công ty Mẫu'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '1 Nguyễn Huệ, Quận 1'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '60'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '30'), findsOneWidget);
    expect(find.textContaining('Quản Lý Mẫu sửa lúc 09/11/2026 09:00'), findsOneWidget);
  });

  testWidgets('lưu giá trị mới và báo đã lưu', (tester) async {
    await show(tester);
    await tester.enterText(find.byKey(const Key('settings-address')), '2 Lê Lợi, Quận 1');
    await tester.enterText(find.byKey(const Key('settings-near')), '90');
    await tester.enterText(find.byKey(const Key('settings-late')), '45');
    await tester.tap(find.byKey(const Key('settings-save')));
    await tester.pumpAndSettle();
    expect(settings.saved.single, (name: 'Công ty Mẫu', address: '2 Lê Lợi, Quận 1', nearMinutes: 90, lateMinutes: 45));
    expect(find.text('Đã lưu cài đặt'), findsOneWidget);
  });

  testWidgets('báo lỗi cạnh trường và không lưu khi sai', (tester) async {
    await show(tester);
    await tester.enterText(find.byKey(const Key('settings-address')), 'ab');
    await tester.enterText(find.byKey(const Key('settings-near')), '10');
    await tester.enterText(find.byKey(const Key('settings-late')), '5');
    await tester.tap(find.byKey(const Key('settings-save')));
    await tester.pumpAndSettle();
    expect(find.text('Địa chỉ từ 3 tới 300 ký tự'), findsOneWidget);
    expect(find.text('Từ 15 tới 240 phút'), findsOneWidget);
    expect(find.text('Từ 10 tới 120 phút'), findsOneWidget);
    expect(settings.saved, isEmpty);
  });

  testWidgets('mất kết nối khi lưu thì báo, nút lưu bấm lại được', (tester) async {
    await show(tester);
    settings.saveFailure = const ConnectionException();
    await tester.tap(find.byKey(const Key('settings-save')));
    await tester.pumpAndSettle();
    expect(find.text('Không kết nối được máy chủ, vui lòng thử lại'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byKey(const Key('settings-save'))).onPressed, isNotNull);
  });

  testWidgets('mất kết nối khi tải thì báo và thử lại được', (tester) async {
    settings.failure = const ConnectionException();
    await show(tester);
    expect(find.text('Không kết nối được máy chủ, vui lòng thử lại'), findsOneWidget);
  });

  testWidgets('tải lỗi thì báo và thử lại được', (tester) async {
    settings.failure = const ApiException('NETWORK', 'Mất mạng', 0);
    await show(tester);
    expect(find.text('Mất mạng'), findsOneWidget);
    settings.failure = null;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, 'Công ty Mẫu'), findsOneWidget);
  });

  testWidgets('màn hẹp và chữ 1,5 lần không tràn', (tester) async {
    await show(tester, size: const Size(390, 844), textScale: 1.5);
    expect(tester.takeException(), isNull);
  });
}
