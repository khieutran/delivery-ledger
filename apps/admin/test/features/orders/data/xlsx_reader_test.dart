import 'dart:io';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/orders/data/xlsx_reader.dart';

Uint8List _workbook(List<List<CellValue?>> rows) {
  final excel = Excel.createExcel();
  final sheet = excel['Sheet1'];
  for (final row in rows) {
    sheet.appendRow(row);
  }
  return Uint8List.fromList(excel.encode()!);
}

void main() {
  final sample = File('../../specs/005-order-intake/don-hang-mau.xlsx').readAsBytesSync();

  test('đọc đủ 28 dòng của file mẫu, bỏ dòng tiêu đề', () {
    final rows = XlsxReader.read(sample);
    expect(rows, hasLength(28));
    expect(rows.first.cells.take(5), ['1', 'NV1', 'chị Lan', 'Tân Bình', 'ĐẦY THÁNG BÉ GÁI']);
    expect(rows.first.rowNumber, 2);
    expect(rows.last.cells[2], 'anh Khang');
  });

  test('ô ngày kiểu ngày và ô số được giữ đúng kiểu', () {
    final bytes = _workbook([
      [TextCellValue('STT')],
      [
        IntCellValue(1),
        TextCellValue('NV1'),
        TextCellValue('chị Mẫu'),
        TextCellValue('Quận 1'),
        TextCellValue('NHÀ MỚI'),
        DateCellValue(year: 2026, month: 11, day: 2),
        DateCellValue(year: 2026, month: 11, day: 8),
        TextCellValue('9h'),
        TextCellValue('12 Đường Mẫu'),
        TextCellValue('0900000201'),
        TextCellValue('Gói Nhà mới'),
        IntCellValue(2890000),
      ],
    ]);
    final row = XlsxReader.read(bytes).single;
    expect(row.cells[6], DateTime(2026, 11, 8));
    expect(row.cells[11], 2890000);
    expect(row.cells[0], 1);
  });

  test('bỏ dòng trống ở giữa và cuối file', () {
    final bytes = _workbook([
      [TextCellValue('STT')],
      [TextCellValue('1'), TextCellValue('NV1'), TextCellValue('chị A')],
      [null, null, null],
      [TextCellValue('2'), TextCellValue('NV1'), TextCellValue('chị B')],
      [TextCellValue(' '), null],
    ]);
    final rows = XlsxReader.read(bytes);
    expect(rows.map((row) => row.cells[2]), ['chị A', 'chị B']);
    expect(rows.map((row) => row.rowNumber), [2, 4]);
  });

  test('quá 500 dòng hoặc file không phải Excel thì báo lỗi rõ ràng', () {
    final big = _workbook([
      [TextCellValue('STT')],
      for (var i = 0; i < 501; i++) [TextCellValue('$i'), TextCellValue('NV1'), TextCellValue('chị $i')],
    ]);
    expect(
      () => XlsxReader.read(big),
      throwsA(isA<XlsxReadException>().having((e) => e.message, 'message', contains('500'))),
    );
    expect(
      () => XlsxReader.read(Uint8List.fromList([1, 2, 3])),
      throwsA(isA<XlsxReadException>().having((e) => e.message, 'message', contains('Excel'))),
    );
    expect(
      () => XlsxReader.read(
        _workbook([
          [TextCellValue('STT')],
        ]),
      ),
      throwsA(isA<XlsxReadException>().having((e) => e.message, 'message', contains('không có đơn'))),
    );
  });
}
