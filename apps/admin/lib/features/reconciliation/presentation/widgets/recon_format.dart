import 'package:flutter/material.dart';

import '../../../../app/admin_theme.dart';

const _methodLabels = {'CASH': 'Tiền mặt', 'TRANSFER': 'Chuyển khoản', 'NONE': 'Không thu thêm'};

String methodLabel(String method) => _methodLabels[method] ?? method;

/// Tiền phải nộp dương: nhân viên nộp; âm: công ty trả nhân viên (hiện số tuyệt đối).
String dueLabel(int dueVnd) => dueVnd < 0 ? 'Công ty trả nhân viên' : 'Tiền phải nộp';

/// Giờ Việt Nam (UTC+7) dạng `dd/MM/yyyy HH:mm`, không theo múi giờ của máy.
String vnTime(DateTime time) {
  final vn = time.toUtc().add(const Duration(hours: 7));
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(vn.day)}/${two(vn.month)}/${vn.year} ${two(vn.hour)}:${two(vn.minute)}';
}

/// Số tiền có dấu chấm ngăn nghìn, giữ dấu trừ: -120000 → "-120.000".
String plainMoney(int value) {
  final digits = value.abs().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
  return value < 0 ? '-$digits' : digits;
}

/// Đọc số tiền gõ tay, cho phép dấu trừ ở đầu và dấu chấm, phẩy, khoảng trắng; sai thì null.
int? parseMoney(String text) {
  final value = text.trim().replaceAll(RegExp(r'[.,\sđ]'), '');
  if (!RegExp(r'^-?\d{1,12}$').hasMatch(value)) return null;
  return int.parse(value);
}

/// Một số trong thanh tổng: nhãn nhỏ phía trên, số tiền phía dưới.
class SummaryFigure extends StatelessWidget {
  const SummaryFigure({super.key, required this.label, required this.value, this.strong = false});

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(fontSize: 12, color: AdminColors.muted)),
      Text(
        value,
        style: TextStyle(
          fontSize: strong ? 20 : 16,
          fontWeight: FontWeight.w700,
          color: strong ? AdminColors.lamDeep : AdminColors.ink,
        ),
      ),
    ],
  );
}
