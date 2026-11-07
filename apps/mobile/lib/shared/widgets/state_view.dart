import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

/// Trạng thái đang tải, trống hoặc lỗi của một màn.
class StateView extends StatelessWidget {
  const StateView.loading({super.key}) : icon = null, title = null, message = null, actionLabel = null, onAction = null;

  const StateView.empty({
    super.key,
    required IconData this.icon,
    required String this.title,
    required String this.message,
    this.actionLabel,
    this.onAction,
  });

  const StateView.error({super.key, required String this.message, required VoidCallback onRetry})
    : icon = Icons.cloud_off_outlined,
      title = null,
      actionLabel = 'Thử lại',
      onAction = onRetry;

  final IconData? icon;
  final String? title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    if (message == null) return const Center(child: CircularProgressIndicator());
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: AppPalette.border),
            const SizedBox(height: 16),
            if (title != null) ...[
              Text(
                title!,
                textAlign: TextAlign.center,
                style: brandSerif(fontSize: 28, color: AppPalette.ink),
              ),
              const SizedBox(height: 6),
            ],
            Text(
              message!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, height: 1.4, color: AppPalette.muted),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 20),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
