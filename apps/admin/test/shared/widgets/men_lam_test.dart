import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/app/admin_theme.dart';
import 'package:so_giao_hang_admin/shared/widgets/men_lam.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  Future<void> show(WidgetTester tester, Widget child) {
    return tester.pumpWidget(
      MaterialApp(
        theme: adminTheme(),
        home: Scaffold(body: Center(child: child)),
      ),
    );
  }

  test('màu chữ đạt tương phản 4,5:1 trên nền của nó', () {
    expect(_contrast(AdminColors.ink, AdminColors.men), greaterThanOrEqualTo(4.5));
    expect(_contrast(AdminColors.lam, AdminColors.menPaper), greaterThanOrEqualTo(4.5));
    expect(_contrast(Colors.white, AdminColors.lam), greaterThanOrEqualTo(4.5));
    expect(_contrast(AdminColors.ink, AdminColors.kim), greaterThanOrEqualTo(4.5));
    expect(_contrast(AdminColors.son, AdminColors.menPaper), greaterThanOrEqualTo(4.5));
    expect(_contrast(AdminColors.muted, AdminColors.menPaper), greaterThanOrEqualTo(4.5));
  });

  test('thanh đơn đang chọn không trùng tông xanh của thanh bên', () {
    expect(AdminColors.kim.computeLuminance(), greaterThan(AdminColors.lam.computeLuminance() * 3));
    expect(HSVColor.fromColor(AdminColors.kim).hue, inInclusiveRange(30, 60));
  });

  testWidgets('con dấu ghi chữ và đọc được bằng trình đọc màn hình', (tester) async {
    await show(tester, const Seal(text: 'Hủy', semanticLabel: 'Đã hủy', color: AdminColors.son));
    expect(find.text('Hủy'), findsOneWidget);
    expect(find.bySemanticsLabel('Đã hủy'), findsOneWidget);
  });

  test('chọn hình mâm cúng theo mẫu trước, rồi theo tên gói', () {
    expect(mamKindFor(templateName: 'Cúng xe mới', packageName: 'Gói 1'), MamKind.xe);
    expect(mamKindFor(templateName: 'THẦN TÀI THỔ ĐỊA', packageName: ''), MamKind.thanTai);
    expect(mamKindFor(templateName: 'Nhà mới', packageName: ''), MamKind.nhaMoi);
    expect(mamKindFor(templateName: 'Thôi nôi bé trai', packageName: ''), MamKind.thoiNoi);
    expect(mamKindFor(templateName: 'Đầy tháng bé gái', packageName: ''), MamKind.dayThang);
    expect(mamKindFor(templateName: 'Cúng mụ bé trai', packageName: ''), MamKind.dayThang);
    expect(mamKindFor(templateName: '', packageName: 'Gói Xe'), MamKind.xe);
    expect(mamKindFor(templateName: '', packageName: 'Gói 2'), MamKind.chung);
  });

  testWidgets('hình mâm cúng có nhãn cho trình đọc màn hình', (tester) async {
    await show(tester, const MamIcon(kind: MamKind.thanTai));
    expect(find.bySemanticsLabel('Mâm thần tài'), findsOneWidget);
  });

  testWidgets('khung chỉ đôi có tiêu đề serif và nội dung', (tester) async {
    await show(
      tester,
      const SizedBox(
        width: 400,
        child: DoubleRuleFrame(title: 'Bảng giá', child: Text('nội dung')),
      ),
    );
    expect(find.text('Bảng giá'), findsOneWidget);
    expect(find.text('nội dung'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('nền men lam vẽ bên dưới nội dung', (tester) async {
    await show(tester, const SizedBox(width: 600, height: 400, child: MenLamBackground(child: Text('trên nền'))));
    expect(find.text('trên nền'), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);
  });

  // CanvasKit vẽ lại cả khung mỗi lần cuộn: nền nhiều nét phải lát từ một ô ảnh vẽ sẵn (đo: cuộn bảng đơn bị khựng).
  testWidgets('nền vân rạn và dải sen lát từ ô ảnh vẽ sẵn, không vẽ lại từng nét mỗi khung', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: 18, child: LotusBand()),
            Expanded(child: MenLamBackground(child: SizedBox.expand())),
          ],
        ),
      ),
    );
    for (final key in ['men-crackle', 'lotus-band']) {
      final box = tester.renderObject(find.byKey(Key(key)));
      expect(box, paintsExactlyCountTimes(#drawPath, 0), reason: key);
      expect(box, paints..rect(), reason: key);
    }
  });
}
