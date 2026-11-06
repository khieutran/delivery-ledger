import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/presentation/widgets/app_footer.dart';

void main() {
  testWidgets('thanh dưới không tràn và hiện đủ ba nhãn', (tester) async {
    // Font trong test nhỏ hơn font thật, nên phóng chữ để sát chiều cao thật.
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: Scaffold(
            bottomNavigationBar: AppFooter(currentIndex: 0, onTap: (_) {}),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Giao Hàng'), findsOneWidget);
    expect(find.text('Thu Nhập'), findsOneWidget);
    expect(find.text('Thêm'), findsOneWidget);
  });
}
