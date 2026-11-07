import 'dart:typed_data';

import 'package:excel/excel.dart';

const maxImportRows = 500;
const maxImportBytes = 2 * 1024 * 1024;

class XlsxReadException implements Exception {
  const XlsxReadException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Một dòng đơn trong file, [rowNumber] tính như Excel (dòng tiêu đề là 1).
class XlsxRow {
  const XlsxRow({required this.rowNumber, required this.cells});

  final int rowNumber;

  /// Chữ, số nguyên hoặc ngày, đúng thứ tự cột trong file.
  final List<Object?> cells;
}

/// Đọc sheet đầu tiên của file `.xlsx`, bỏ dòng tiêu đề và dòng trống.
class XlsxReader {
  XlsxReader._();

  static List<XlsxRow> read(Uint8List bytes) {
    if (bytes.length > maxImportBytes) throw const XlsxReadException('File lớn hơn 2 MB');
    final Excel workbook;
    try {
      workbook = Excel.decodeBytes(bytes);
    } on Object {
      throw const XlsxReadException('File không phải Excel .xlsx hợp lệ');
    }
    if (workbook.tables.isEmpty) throw const XlsxReadException('File không có đơn nào');
    final sheet = workbook.tables.values.first;
    final rows = <XlsxRow>[];
    for (final (index, row) in sheet.rows.indexed.skip(1)) {
      final cells = row.map((cell) => _value(cell?.value)).toList();
      if (cells.every((cell) => cell == null || (cell is String && cell.isEmpty))) continue;
      rows.add(XlsxRow(rowNumber: index + 1, cells: cells));
      if (rows.length > maxImportRows) throw const XlsxReadException('Mỗi lần nhập tối đa $maxImportRows dòng');
    }
    if (rows.isEmpty) throw const XlsxReadException('File không có đơn nào');
    return rows;
  }

  static Object? _value(CellValue? value) {
    return switch (value) {
      null => null,
      TextCellValue() => value.value.toString().trim(),
      IntCellValue() => value.value,
      DoubleCellValue() => value.value == value.value.roundToDouble() ? value.value.toInt() : value.value,
      DateCellValue() => DateTime(value.year, value.month, value.day),
      DateTimeCellValue() => DateTime(value.year, value.month, value.day),
      BoolCellValue() => value.value.toString(),
      FormulaCellValue() => value.formula,
      TimeCellValue() => '${value.hour}:${value.minute.toString().padLeft(2, '0')}',
    };
  }
}
