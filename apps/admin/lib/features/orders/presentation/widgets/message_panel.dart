import 'package:flutter/material.dart';

import '../../../../shared/widgets/admin_panel.dart';

/// Ô dán tin nhắn xác nhận đơn và nút đọc tin nhắn để điền sẵn các trường.
class MessagePanel extends StatelessWidget {
  const MessagePanel({super.key, required this.controller, required this.onRead});

  final TextEditingController controller;
  final VoidCallback onRead;

  @override
  Widget build(BuildContext context) {
    return AdminPanel(
      title: 'Dán tin nhắn',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const Key('order-message'),
            controller: controller,
            minLines: 3,
            maxLines: 8,
            decoration: const InputDecoration(hintText: 'Dán tin nhắn xác nhận đơn vào đây'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const Key('order-read-message'),
            onPressed: onRead,
            icon: const Icon(Icons.auto_fix_high_outlined),
            label: const Text('Đọc tin nhắn'),
          ),
        ],
      ),
    );
  }
}
