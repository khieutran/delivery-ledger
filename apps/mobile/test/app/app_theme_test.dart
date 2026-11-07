import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/app/app_theme.dart';

double _contrast(Color a, Color b) {
  final light = a.computeLuminance() > b.computeLuminance() ? a : b;
  final dark = identical(light, a) ? b : a;
  return (light.computeLuminance() + 0.05) / (dark.computeLuminance() + 0.05);
}

void main() {
  test('chữ trên mọi thẻ trạng thái đạt tương phản 4,5:1', () {
    for (final style in OrderStatusStyle.values) {
      expect(_contrast(style.foreground, style.background), greaterThanOrEqualTo(4.5), reason: style.name);
    }
  });

  test('màu chữ và nút hành động đạt tương phản 4,5:1', () {
    for (final color in [
      CourierColors.start,
      CourierColors.end,
      CourierColors.complete,
      CourierColors.money,
      CourierColors.deposit,
      CourierColors.note,
    ]) {
      expect(_contrast(color, Colors.white), greaterThanOrEqualTo(4.5));
    }
  });

  test('bốn trạng thái có màu khác nhau', () {
    expect(OrderStatusStyle.values.map((style) => style.background).toSet(), hasLength(4));
  });
}
