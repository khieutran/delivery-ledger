import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

void main() {
  // Các ô A2:L2 của don-hang-mau.xlsx, giữ nguyên nội dung trong file.
  const first = <Object?>[
    '1',
    'NV1',
    'chị Lan',
    'Tân Bình',
    'ĐẦY THÁNG BÉ GÁI',
    '02/11/2026',
    '08/11/2026',
    '3h chiều',
    '162 Hẻm 12 Đường Mẫu D',
    '0900000101 - 0900000501',
    'Gói 1, đã cọc 500k, thêm 1 dĩa xôi',
    '999.000đ',
  ];
  final packages = {'Gói 1': 999000, 'Gói 2': 1990000};
  final templates = {'ĐẦY THÁNG BÉ GÁI'};

  OrderTableRowParser parser({DateTime? now}) =>
      OrderTableRowParser(packagePrices: packages, templateNames: templates, now: now ?? DateTime(2026, 11, 7));

  test('đọc đúng 12 ô của dòng mẫu và giữ cả hai số điện thoại', () {
    final row = parser().parse(first, rowNumber: 2);
    expect(row.errors, isEmpty);
    expect(row.isDuplicate, isFalse);
    final draft = row.draft;
    expect(draft.staffLabel, 'NV1');
    expect(draft.customerName, 'chị Lan');
    expect(draft.district, 'Tân Bình');
    expect(draft.templateName, 'ĐẦY THÁNG BÉ GÁI');
    expect(draft.orderDate, DateTime(2026, 11, 2));
    expect(draft.ceremonyDate, DateTime(2026, 11, 8));
    expect(draft.ceremonyTime, '15:00');
    expect(draft.address, '162 Hẻm 12 Đường Mẫu D');
    expect(draft.phones, ['0900000101', '0900000501']);
    expect(draft.primaryPhone, '0900000101');
    expect(draft.packageName, 'Gói 1');
    expect(draft.priceVnd, 999000);
    expect(draft.depositVnd, 500000);
    expect(draft.note, first[10]);
  });

  test('thiếu ngày hoặc địa chỉ hoặc giá lỗi riêng từng trường', () {
    for (final field in [6, 8, 11]) {
      final cells = [...first];
      cells[field] = '';
      final row = parser().parse(cells, rowNumber: 2);
      expect(row.errors, isNotEmpty, reason: 'Cột $field');
    }
    final invalidPrice = [...first];
    invalidPrice[11] = 'không rõ';
    expect(parser().parse(invalidPrice, rowNumber: 2).errors, anyElement(contains('giá')));
  });

  test('cọc lớn hơn giá lỗi; ngày quá khứ cảnh báo', () {
    final deposit = [...first];
    deposit[10] = 'Gói 1, đã cọc 1200k';
    expect(parser().parse(deposit, rowNumber: 2).errors, anyElement(contains('cọc')));
    expect(parser(now: DateTime(2026, 11, 9)).parse(first, rowNumber: 2).warnings, anyElement(contains('qua')));
  });

  test('gói, mẫu lạ được đánh dấu và giá khác bảng giá có chênh lệch', () {
    final changed = [...first];
    changed[4] = 'MẪU LẠ';
    changed[10] = 'Gói lạ';
    changed[11] = '1.199.000đ';
    final row = parser().parse(changed, rowNumber: 2);
    expect(row.unknownPackage, isTrue);
    expect(row.unknownTemplate, isTrue);
    final priceChanged = [...first];
    priceChanged[11] = '1.199.000đ';
    expect(parser().parse(priceChanged, rowNumber: 2).priceDifferenceVnd, 200000);
  });

  test('dòng sau trùng số chính và ngày trong cùng file', () {
    final p = parser();
    expect(p.parse(first, rowNumber: 2).isDuplicate, isFalse);
    expect(p.parse(first, rowNumber: 3).isDuplicate, isTrue);
  });

  test('kiểm tra lại dòng đã sửa: sửa hết lỗi thì hợp lệ, gói đổi thì tính lại chênh lệch', () {
    final p = parser();
    final broken = [...first];
    broken[8] = '';
    final row = p.parse(broken, rowNumber: 2);
    expect(row.isValid, isFalse);

    final fixed = p.evaluate(row.draft.copyWith(address: '12 Đường Mẫu', packageName: 'Gói 2'), rowNumber: 2);
    expect(fixed.isValid, isTrue);
    expect(fixed.isDuplicate, isFalse);
    expect(fixed.priceDifferenceVnd, 999000 - 1990000);
    expect(fixed.draft.address, '12 Đường Mẫu');
  });
}
