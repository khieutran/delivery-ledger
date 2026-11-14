import 'dart:io';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/orders/presentation/screens/import_page.dart';

import '../../../../support/fake_catalog.dart';
import '../../../../support/fake_orders.dart';

Uint8List _oneRow(List<String> cells) {
  final excel = Excel.createExcel();
  final sheet = excel['Sheet1'];
  sheet.appendRow([TextCellValue('STT')]);
  sheet.appendRow(cells.map(TextCellValue.new).toList());
  return Uint8List.fromList(excel.encode()!);
}

const _validRow = [
  '1',
  'NV1',
  'chị Thử',
  'Quận 1',
  'NHÀ MỚI',
  '01/11/2030',
  '08/11/2030',
  '9h',
  '12 Đường Mẫu',
  '0900000301',
  'Gói Nhà mới, đã cọc 500k',
  '2.890.000đ',
];

void main() {
  late FakeOrders orders;
  final sample = File('../../specs/005-order-intake/don-hang-mau.xlsx').readAsBytesSync();
  final save = find.byKey(const Key('import-save'));

  Future<void> show(WidgetTester tester, Uint8List bytes, {String name = 'don-hang-mau.xlsx'}) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  final saved = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => ImportPage(
                        orders: orders,
                        catalog: FakeCatalogRepository(),
                        pickFile: () async => (name: name, bytes: bytes),
                        today: DateTime(2026, 11, 7),
                      ),
                    ),
                  );
                  if (saved == true && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('đã lưu')));
                  }
                },
                child: const Text('mở'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('mở'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('import-pick')));
    await tester.pumpAndSettle();
  }

  setUp(() => orders = FakeOrders());

  testWidgets('xem trước 28 dòng của file mẫu, chọn sẵn tất cả dòng hợp lệ', (tester) async {
    await show(tester, sample);
    expect(find.text('don-hang-mau.xlsx'), findsOneWidget);
    expect(find.textContaining('28 dòng'), findsOneWidget);
    expect(find.text('chị Lan'), findsOneWidget);
    expect(find.text('Lưu 28 đơn'), findsOneWidget);
  });

  testWidgets('dòng trùng trên máy chủ bị bỏ chọn và có nhãn trùng', (tester) async {
    orders.serverDuplicates = [0];
    await show(tester, sample);
    expect(find.text('Trùng'), findsOneWidget);
    expect(find.text('Lưu 27 đơn'), findsOneWidget);
    await tester.tap(find.byKey(const Key('import-row-0')));
    await tester.pump();
    expect(find.text('Lưu 28 đơn'), findsOneWidget);
  });

  testWidgets('dòng lỗi không chọn được, sửa xong thì chọn được', (tester) async {
    final broken = [..._validRow]..[8] = '';
    await show(tester, _oneRow(broken), name: 'loi.xlsx');
    expect(find.text('Thiếu địa chỉ'), findsOneWidget);
    expect(save, findsNothing);

    await tester.tap(find.byTooltip('Sửa dòng 2'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('edit-address')), '12 Đường Mẫu');
    await tester.tap(find.byKey(const Key('edit-save')));
    await tester.pumpAndSettle();
    expect(find.text('Thiếu địa chỉ'), findsNothing);
    expect(find.text('Lưu 1 đơn'), findsOneWidget);
  });

  testWidgets('gói lạ và giá khác bảng giá được cảnh báo', (tester) async {
    final odd = [..._validRow]
      ..[10] = 'Gói Lạ, đã cọc 500k'
      ..[11] = '3.000.000đ';
    await show(tester, _oneRow(odd), name: 'la.xlsx');
    expect(find.text('Gói chưa có trong danh mục'), findsOneWidget);
    final priced = [..._validRow]..[11] = '3.000.000đ';
    await tester.pageBack();
    await tester.pumpAndSettle();
    await show(tester, _oneRow(priced), name: 'gia.xlsx');
    expect(find.textContaining('+110.000đ'), findsOneWidget);
  });

  testWidgets('lưu gửi đúng các dòng đã chọn rồi quay về danh sách', (tester) async {
    await show(tester, _oneRow(_validRow), name: 'mot.xlsx');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(orders.imported, hasLength(1));
    final sent = orders.imported.single;
    expect(sent['fileName'], 'mot.xlsx');
    expect(sent['rowCount'], 1);
    final row = (sent['rows'] as List).single as Map<String, dynamic>;
    expect(row, containsPair('customerName', 'chị Thử'));
    expect(row, containsPair('ceremonyDate', '2030-11-08'));
    expect(row, containsPair('ceremonyTime', '09:00'));
    expect(row, containsPair('packageId', 'p6'));
    expect(row, containsPair('templateId', 't7'));
    expect(row, containsPair('depositVnd', 500000));
    expect(row, containsPair('source', 'EXCEL'));
    // Hàng hóa lấy từ hàng chuẩn của gói trong file, không từ mẫu (specs/013 FR-002).
    expect((row['items'] as List).map((item) => (item as Map)['name']), ['Gà luộc', 'Xôi']);
    expect(find.text('đã lưu'), findsOneWidget);
  });

  testWidgets('file không phải Excel thì báo lỗi rõ ràng', (tester) async {
    await show(tester, Uint8List.fromList([1, 2, 3]), name: 'sai.txt');
    expect(find.textContaining('Excel'), findsWidgets);
    expect(save, findsNothing);
  });
}
