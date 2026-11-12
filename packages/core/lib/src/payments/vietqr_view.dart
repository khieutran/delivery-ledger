import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../orders/vnd.dart';
import '../theme/app_palette.dart';
import 'banks.dart';
import 'vietqr.dart';

/// Mã VietQR kèm thông tin để khách chuyển tay nếu không quét được.
class VietQrView extends StatelessWidget {
  const VietQrView({
    super.key,
    required this.bin,
    required this.account,
    required this.accountName,
    required this.amountVnd,
    required this.content,
    this.size = 220,
    this.showDetails = true,
  });

  final String bin;
  final String account;
  final String accountName;
  final int amountVnd;
  final String content;
  final double size;

  /// false: chỉ vẽ mã, khi bên cạnh đã có sẵn ô ngân hàng, số tài khoản (xem trước ở Cài đặt).
  final bool showDetails;

  @override
  Widget build(BuildContext context) {
    final payload = vietQrPayload(bin: bin, account: account, amountVnd: amountVnd, content: content);
    final note = vietQrContent(content);
    Widget row(String label, String value, {bool strong = false}) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(label, style: const TextStyle(color: AppPalette.muted, fontSize: 14)),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: TextStyle(
                color: AppPalette.ink,
                fontSize: strong ? 17 : 15,
                fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: QrImageView(
              key: const Key('vietqr'),
              data: payload,
              size: size,
              semanticsLabel: 'Mã VietQR chuyển ${Vnd.format(amountVnd)}',
            ),
          ),
        ),
        if (showDetails) ...[
          const SizedBox(height: 8),
          row('Ngân hàng', vietQrBankName(bin) ?? bin),
          row('Số tài khoản', account),
          row('Chủ tài khoản', accountName),
          if (amountVnd > 0) row('Số tiền', Vnd.format(amountVnd), strong: true),
          if (note.isNotEmpty) row('Nội dung', note),
        ],
      ],
    );
  }
}
