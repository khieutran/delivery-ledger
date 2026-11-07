import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

void main() {
  test('mùng 1 Tết các năm gần đây', () {
    expect(LunarDate.fromSolar(DateTime(2025, 1, 29)), const LunarDate(day: 1, month: 1, year: 2025));
    expect(LunarDate.fromSolar(DateTime(2026, 2, 17)), const LunarDate(day: 1, month: 1, year: 2026));
    expect(LunarDate.fromSolar(DateTime(2026, 2, 16)), const LunarDate(day: 29, month: 12, year: 2025));
  });

  test('năm 2025 có tháng 6 nhuận', () {
    expect(LunarDate.fromSolar(DateTime(2025, 7, 25)), const LunarDate(day: 1, month: 6, year: 2025, leap: true));
    expect(LunarDate.fromSolar(DateTime(2025, 7, 24)), const LunarDate(day: 30, month: 6, year: 2025));
  });

  test('các ngày cúng trong file mẫu', () {
    expect(LunarDate.fromSolar(DateTime(2026, 11, 8)).label, '30/9 âm');
    expect(LunarDate.fromSolar(DateTime(2026, 11, 10)).label, 'mùng 2/10 âm');
    expect(LunarDate.fromSolar(DateTime(2026, 11, 14)).label, 'mùng 6/10 âm');
  });

  test('nhãn có chữ nhuận và ngày từ 11 trở đi không có chữ mùng', () {
    expect(const LunarDate(day: 1, month: 6, year: 2025, leap: true).label, 'mùng 1/6 nhuận âm');
    expect(const LunarDate(day: 15, month: 8, year: 2026).label, '15/8 âm');
  });
}
