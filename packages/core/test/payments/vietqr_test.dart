import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

void main() {
  group('vietQrPayload', () {
    test('mã có số tiền đúng chuẩn EMVCo của NAPAS, kể cả CRC (tính tay)', () {
      expect(
        vietQrPayload(bin: '970436', account: '0123456789', amountVnd: 1000000, content: 'DH000123'),
        '00020101021238540010A00000072701240006970436011001234567890208QRIBFTTA'
        '5303704540710000005802VN62120808DH000123630445F0',
      );
    });

    test('số tiền 0 thì là mã tĩnh, không có trường số tiền và nội dung rỗng thì bỏ', () {
      expect(
        vietQrPayload(bin: '970436', account: '0123456789', amountVnd: 0, content: ''),
        '00020101021138540010A00000072701240006970436011001234567890208QRIBFTTA53037045802VN63046A15',
      );
    });

    test('CRC-16/CCITT-FALSE đúng giá trị kiểm chuẩn', () {
      expect(crc16Ccitt('123456789'), '29B1');
    });

    test('nội dung bỏ dấu, bỏ ký tự lạ, tối đa 25 ký tự', () {
      expect(vietQrContent('Đơn số 12 – chị Hà!'), 'Don so 12 chi Ha');
      expect(vietQrContent('x' * 30), 'x' * 25);
    });

    test('số tiền âm hoặc tài khoản sai bị từ chối', () {
      expect(() => vietQrPayload(bin: '970436', account: '0123456789', amountVnd: -1, content: ''), throwsArgumentError);
      expect(() => vietQrPayload(bin: '97', account: '0123456789', amountVnd: 1, content: ''), throwsArgumentError);
      expect(() => vietQrPayload(bin: '970436', account: '12ab', amountVnd: 1, content: ''), throwsArgumentError);
    });
  });

  test('danh sách ngân hàng có tên và BIN 6 chữ số, tra được theo BIN', () {
    expect(vietQrBanks, isNotEmpty);
    for (final bank in vietQrBanks) {
      expect(bank.bin, matches(RegExp(r'^\d{6}$')));
      expect(bank.name, isNotEmpty);
    }
    expect(vietQrBankName('970436'), 'Vietcombank');
    expect(vietQrBankName('000000'), isNull);
  });

  testWidgets('VietQrView hiện mã, ngân hàng, số tài khoản, tên, số tiền và nội dung', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: VietQrView(
              bin: '970436',
              account: '0123456789',
              accountName: 'CONG TY MAU',
              amountVnd: 1000000,
              content: 'DH000123',
            ),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('vietqr')), findsOneWidget);
    expect(find.text('Vietcombank'), findsOneWidget);
    expect(find.text('0123456789'), findsOneWidget);
    expect(find.text('CONG TY MAU'), findsOneWidget);
    expect(find.text('1.000.000đ'), findsOneWidget);
    expect(find.text('DH000123'), findsOneWidget);
  });

  testWidgets('VietQrView chỉ vẽ mã khi tắt dòng thông tin', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: VietQrView(
            bin: '970436',
            account: '0123456789',
            accountName: 'CONG TY MAU',
            amountVnd: 10000,
            content: 'THU NGHIEM',
            showDetails: false,
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('vietqr')), findsOneWidget);
    expect(find.text('Vietcombank'), findsNothing);
    expect(find.text('10.000đ'), findsNothing);
  });
}
