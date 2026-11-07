import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_core/src/intro/paper_tear.dart';

void main() {
  for (final size in const [Size(320, 568), Size(390, 844), Size(1440, 900)]) {
    group('màn ${size.width.toInt()}x${size.height.toInt()}', () {
      final pieces = tearPieces(size);

      test('mọi điểm trên màn hình thuộc đúng một mảnh', () {
        for (var y = 3.5; y < size.height; y += 17) {
          for (var x = 2.5; x < size.width; x += 13) {
            final owners = pieces.where((piece) => piece.shape.contains(Offset(x, y)));
            expect(owners.length, 1, reason: 'điểm ($x, $y)');
          }
        }
      });

      test('có mảnh bay lên, mảnh bay xuống và cột hai bên lệch nhau', () {
        final up = pieces.where((piece) => piece.direction < 0).toList();
        final down = pieces.where((piece) => piece.direction > 0).toList();
        expect(up.length, greaterThanOrEqualTo(4));
        expect(down.length, up.length + 1);
        expect(up.first.shape.getBounds().right, isNot(closeTo(down.first.shape.getBounds().right, 8)));
      });

      test('mảnh liền kề không rời đi cùng lúc, mảnh nào cũng kịp ra khỏi màn', () {
        for (var i = 1; i < pieces.length; i++) {
          expect((pieces[i].delay - pieces[i - 1].delay).abs(), greaterThan(0.02));
        }
        for (final piece in pieces) {
          expect(piece.delay, inInclusiveRange(0, tearMaxDelay));
        }
      });

      test('đường rách lởm chởm, không phải đường thẳng', () {
        final bottoms = pieces
            .where((piece) => piece.direction < 0)
            .map((piece) => piece.shape.getBounds().bottom.round())
            .toSet();
        expect(bottoms.length, greaterThan(1));
      });
    });
  }

  test('cùng kích thước thì mảnh xé giống hệt nhau', () {
    final first = tearPieces(const Size(390, 844));
    final second = tearPieces(const Size(390, 844));
    expect(first.map((piece) => piece.shape.getBounds()), second.map((piece) => piece.shape.getBounds()));
  });
}
