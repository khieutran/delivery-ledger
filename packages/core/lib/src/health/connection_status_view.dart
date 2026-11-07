import 'package:flutter/material.dart';

import 'health_client.dart';

/// Hiện trạng thái kết nối backend. Tự kiểm tra khi mở, có nút thử lại khi lỗi.
class ConnectionStatusView extends StatefulWidget {
  const ConnectionStatusView({super.key, required this.check});

  final HealthCheck check;

  @override
  State<ConnectionStatusView> createState() => _ConnectionStatusViewState();
}

class _ConnectionStatusViewState extends State<ConnectionStatusView> {
  HealthResult? _result;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    if (_result != null) setState(() => _result = null);
    final result = await widget.check();
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    if (result == null) {
      return const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Đang kiểm tra kết nối...'),
        ],
      );
    }

    final (icon, color, title) = switch (result.state) {
      HealthState.connected => (Icons.check_circle, Colors.green, 'Đã kết nối máy chủ'),
      HealthState.unhealthy => (Icons.warning_amber, Colors.orange, 'Máy chủ đang gặp sự cố'),
      HealthState.disconnected => (Icons.cloud_off, Colors.red, 'Mất kết nối tới máy chủ'),
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 48, color: color),
        const SizedBox(height: 16),
        Text(title, textAlign: TextAlign.center),
        if (result.version != null) ...[
          const SizedBox(height: 8),
          Text('Phiên bản: ${result.version}'),
        ],
        if (result.state != HealthState.connected) ...[
          const SizedBox(height: 16),
          ElevatedButton(onPressed: _run, child: const Text('Thử lại')),
        ],
      ],
    );
  }
}
