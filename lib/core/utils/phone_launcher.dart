import 'package:url_launcher/url_launcher.dart';

/// PhoneLauncher - Mở ứng dụng gọi điện từ chuỗi số điện thoại trong đơn.
class PhoneLauncher {
  PhoneLauncher._();

  /// Lấy số đầu tiên trong chuỗi dạng "0900000001 - 0900000002".
  static String? firstNumber(String raw) {
    final number = raw.split(' - ').first.replaceAll(RegExp(r'[^\d+]'), '');
    return number.isEmpty ? null : number;
  }

  static Future<void> dial(String raw) async {
    final number = firstNumber(raw);
    if (number == null) return;
    await launchUrl(Uri(scheme: 'tel', path: number));
  }
}
