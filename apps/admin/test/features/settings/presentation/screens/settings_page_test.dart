import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/settings/data/settings_repository.dart';
import 'package:so_giao_hang_admin/features/settings/data/wage_rates_repository.dart';
import 'package:so_giao_hang_admin/features/settings/presentation/screens/settings_page.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

class FakeSettings implements SettingsRepository {
  CompanySettings value = CompanySettings(
    name: 'Công ty Mẫu',
    address: '1 Nguyễn Huệ, Quận 1',
    nearMinutes: 60,
    lateMinutes: 30,
    phone: '0900000100',
    updatedAt: DateTime.utc(2026, 11, 9, 2),
    updatedBy: 'Quản Lý Mẫu',
  );
  Object? failure;
  Object? saveFailure;
  final saved = <({String name, String address, int nearMinutes, int lateMinutes})>[];
  final savedBank = <({String bin, String account, String name})>[];
  final savedPhone = <String?>[];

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
    ({String bin, String account, String name})? bank,
    String? phone,
  }) async {
    if (saveFailure != null) throw saveFailure!;
    savedPhone.add(phone);
    if (bank != null) {
      savedBank.add(bank);
    } else {
      saved.add((name: name, address: address, nearMinutes: nearMinutes, lateMinutes: lateMinutes));
    }
    value = CompanySettings(
      name: name,
      address: address,
      nearMinutes: nearMinutes,
      lateMinutes: lateMinutes,
      bankBin: bank?.bin ?? '',
      bankAccount: bank?.account ?? '',
      bankAccountName: bank?.name ?? '',
      phone: phone ?? value.phone,
      updatedAt: DateTime.utc(2026, 11, 9, 3),
      updatedBy: 'Quản Lý Mẫu',
    );
    return value;
  }
}

/// Bảng giá giả: mức mặc định và một mức của quản lý từ ngày mai.
class FakeWageRates implements WageRatesRepository {
  final created = <({int firstOrderVnd, int nextOrderVnd, int freeMeters, int perKmVnd, DateTime effectiveFrom})>[];
  static final _default = WageRateEntry(
    id: 'r0',
    firstOrderVnd: 120000,
    nextOrderVnd: 100000,
    freeMeters: 15000,
    perKmVnd: 5000,
    effectiveFrom: DateTime(2026, 1, 1),
  );

  @override
  Future<WageRates> get() async => WageRates(
    current: _default,
    history: [
      WageRateEntry(
        id: 'r1',
        firstOrderVnd: 120000,
        nextOrderVnd: 110000,
        freeMeters: 15000,
        perKmVnd: 5000,
        effectiveFrom: DateTime(2026, 11, 13),
        createdBy: 'Quản Lý Mẫu',
      ),
      _default,
    ],
  );

  @override
  Future<WageRateEntry> create({
    required int firstOrderVnd,
    required int nextOrderVnd,
    required int freeMeters,
    required int perKmVnd,
    required DateTime effectiveFrom,
  }) async {
    created.add((
      firstOrderVnd: firstOrderVnd,
      nextOrderVnd: nextOrderVnd,
      freeMeters: freeMeters,
      perKmVnd: perKmVnd,
      effectiveFrom: effectiveFrom,
    ));
    return _default;
  }
}

void main() {
  late FakeSettings settings;
  late FakeWageRates rates;

  Future<void> show(WidgetTester tester, {Size size = const Size(1280, 900), double textScale = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: Scaffold(
              body: SettingsPage(repository: settings, wageRates: rates, today: DateTime(2026, 11, 12)),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    settings = FakeSettings();
    rates = FakeWageRates();
  });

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

  testWidgets('ô Số điện thoại: hiện số đang lưu, lưu số mới (specs/013 US5)', (tester) async {
    await show(tester);
    expect(find.widgetWithText(TextFormField, '0900000100'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('settings-phone')), '0900.000-200');
    await tester.tap(find.byKey(const Key('settings-save')));
    await tester.pumpAndSettle();
    expect(settings.savedPhone.single, '0900.000-200');
  });

  testWidgets('số điện thoại sai thì báo ngay dưới ô, không lưu; để trống được', (tester) async {
    await show(tester);
    await tester.enterText(find.byKey(const Key('settings-phone')), '12345');
    await tester.tap(find.byKey(const Key('settings-save')));
    await tester.pumpAndSettle();
    expect(find.text('Số điện thoại cần 10 chữ số, bắt đầu bằng 0'), findsOneWidget);
    expect(settings.savedPhone, isEmpty);
    await tester.enterText(find.byKey(const Key('settings-phone')), '');
    await tester.tap(find.byKey(const Key('settings-save')));
    await tester.pumpAndSettle();
    expect(settings.savedPhone.single, '');
  });

  testWidgets('máy chủ báo lỗi ô phone thì hiện dưới ô', (tester) async {
    await show(tester);
    settings.saveFailure = const ApiException('VALIDATION_ERROR', 'Số này không dùng được', 400, field: 'phone');
    await tester.tap(find.byKey(const Key('settings-save')));
    await tester.pumpAndSettle();
    final field = find.byKey(const Key('settings-phone'));
    expect(find.descendant(of: field, matching: find.text('Số này không dùng được')), findsOneWidget);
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
  testWidgets('màn rộng: Công ty và Tài khoản nhận tiền cạnh nhau, Bảng giá công trải ngang bên dưới', (tester) async {
    await show(tester, size: const Size(1440, 1000));
    final company = tester.getRect(find.byKey(const Key('settings-company')));
    final bank = tester.getRect(find.byKey(const Key('settings-bank-panel')));
    final rates = tester.getRect(find.byKey(const Key('settings-rates')));
    expect(bank.top, company.top);
    expect(bank.left, greaterThan(company.right));
    expect(rates.top, greaterThan(company.bottom));
    expect(rates.width, greaterThan(company.width + bank.width));
  });

  group('tài khoản nhận tiền (Phase 6 US5)', () {
    testWidgets('chọn ngân hàng, kiểm số tài khoản, tên in hoa không dấu, xem trước VietQR rồi lưu', (tester) async {
      await show(tester);
      expect(find.byKey(const Key('vietqr')), findsNothing);
      await tester.ensureVisible(find.byKey(const Key('settings-bank')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-bank')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vietcombank').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('settings-bank-account')), '01234');
      await tester.enterText(find.byKey(const Key('settings-bank-name')), 'công ty mẫu');
      await tester.ensureVisible(find.byKey(const Key('settings-bank-save')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-bank-save')));
      await tester.pumpAndSettle();
      expect(find.text('Số tài khoản gồm 6 tới 19 chữ số'), findsOneWidget);
      expect(find.text('Viết in hoa không dấu, tối đa 50 ký tự'), findsOneWidget);
      expect(settings.savedBank, isEmpty);

      await tester.enterText(find.byKey(const Key('settings-bank-account')), '0123456789');
      await tester.enterText(find.byKey(const Key('settings-bank-name')), 'cong ty mau');
      await tester.pumpAndSettle();
      // Gõ chữ thường cũng thành chữ in hoa.
      expect(find.widgetWithText(TextFormField, 'CONG TY MAU'), findsOneWidget);
      expect(find.byKey(const Key('vietqr')), findsOneWidget);
      expect(find.text('Mã mẫu 10.000đ, quét thử bằng app ngân hàng'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('settings-bank-save')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-bank-save')));
      await tester.pumpAndSettle();
      expect(settings.savedBank.single, (bin: '970436', account: '0123456789', name: 'CONG TY MAU'));
      expect(find.text('Đã lưu tài khoản nhận tiền'), findsOneWidget);
    });
  });

  group('bảng giá công giao (Phase 6 US5)', () {
    testWidgets('hiện mức đang áp dụng và lịch sử kèm người sửa', (tester) async {
      await show(tester);
      expect(
        find.text('Đang áp dụng từ 01/01/2026: đơn đầu 120.000đ, đơn sau 100.000đ, miễn 15 km, 5.000đ/km'),
        findsOneWidget,
      );
      final future = find.byKey(const Key('rate-history-r1'));
      expect(find.descendant(of: future, matching: find.text('13/11/2026')), findsOneWidget);
      expect(find.descendant(of: future, matching: find.text('110.000đ')), findsOneWidget);
      expect(find.descendant(of: future, matching: find.text('Quản Lý Mẫu')), findsOneWidget);
      expect(find.descendant(of: future, matching: find.text('Sắp áp dụng')), findsOneWidget);
      final current = find.byKey(const Key('rate-history-r0'));
      expect(find.descendant(of: current, matching: find.text('Mặc định')), findsOneWidget);
      expect(find.descendant(of: current, matching: find.text('Đang áp dụng')), findsOneWidget);
    });

    testWidgets('thêm mức mới: điền sẵn mức hiện tại, mặc định áp dụng từ ngày mai, km có phần thập phân', (tester) async {
      await show(tester);
      await tester.ensureVisible(find.byKey(const Key('rate-add')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('rate-add')));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextFormField, '100.000'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('rate-next')), '110.000');
      await tester.enterText(find.byKey(const Key('rate-free')), '12,5');
      await tester.ensureVisible(find.byKey(const Key('rate-save')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('rate-save')));
      await tester.pumpAndSettle();
      final created = rates.created.single;
      expect(created.nextOrderVnd, 110000);
      expect(created.freeMeters, 12500);
      expect(created.effectiveFrom, DateTime(2026, 11, 13));
      expect(find.text('Đã lưu bảng giá, áp dụng từ 13/11/2026'), findsOneWidget);
    });

    testWidgets('chặn số sai và ngày trước hôm nay', (tester) async {
      await show(tester);
      await tester.ensureVisible(find.byKey(const Key('rate-add')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('rate-add')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('rate-first')), '');
      await tester.enterText(find.byKey(const Key('rate-free')), '12,55');
      await tester.ensureVisible(find.byKey(const Key('rate-save')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('rate-save')));
      await tester.pumpAndSettle();
      expect(find.text('Nhập số tiền nguyên, không âm'), findsOneWidget);
      expect(find.text('Số km, tối đa một chữ số thập phân'), findsOneWidget);
      expect(rates.created, isEmpty);

      await tester.ensureVisible(find.byKey(const Key('rate-day')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('rate-day')));
      await tester.pumpAndSettle();
      final picker = tester.widget<DatePickerDialog>(find.byType(DatePickerDialog));
      expect(picker.firstDate, DateTime(2026, 11, 12));
    });
  });
}
