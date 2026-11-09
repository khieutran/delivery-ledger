import 'package:flutter/material.dart';

/// Giải thích vì sao app ghi vị trí trước khi hệ thống hỏi quyền (nguyên tắc riêng tư vị trí).
Future<bool> showLocationConsent(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Ghi quãng đường khi chạy đơn'),
        content: const Text(
          'Sổ Giao Hàng chỉ ghi vị trí trong lúc chạy đơn, từ khi bấm Xuất phát tới khi bấm Tới nơi, '
          'để tính số km của chặng. Trong lúc ghi, máy luôn có thông báo "Đang chạy đơn". '
          'Ngoài lúc đó app không theo dõi vị trí. Bước sau máy sẽ hỏi quyền vị trí; '
          'không cho phép thì vẫn chạy đơn được nhưng phải tự nhập km.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Để sau')),
          FilledButton(
            key: const Key('location-consent-ok'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Đã hiểu'),
          ),
        ],
      ),
    ) ??
    false;
