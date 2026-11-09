import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../app/admin_theme.dart';
import 'men_lam.dart';

/// Tiêu đề trang theo cùng khuôn với màn Đơn hàng: chữ serif bên trái, nút bên phải trên một hàng.
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.subtitle, this.actions = const []});

  /// Lề của tiêu đề, dùng chung với thanh lọc màn Đơn hàng.
  static const padding = EdgeInsets.fromLTRB(28, 24, 28, 14);

  /// Kiểu chữ tiêu đề trang.
  static TextStyle get titleStyle => brandSerif(fontSize: 46, color: AdminColors.lamDeep);

  final String title;
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final heading = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: titleStyle),
        if (subtitle != null) Text(subtitle!, style: const TextStyle(fontSize: 14, color: AdminColors.muted)),
      ],
    );
    return Padding(
      padding: padding,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Màn hẹp: nút xuống dưới tiêu đề và được thu nhỏ thay vì tràn.
          final buttons = Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              for (final action in actions)
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: constraints.maxWidth),
                  child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: action),
                ),
            ],
          );
          if (constraints.maxWidth < 560) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                heading,
                if (actions.isNotEmpty) ...[const SizedBox(height: 10), buttons],
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: heading),
              const SizedBox(width: 16),
              buttons,
            ],
          );
        },
      ),
    );
  }
}

/// Một phần nội dung trong khung chỉ lam đôi.
class AdminPanel extends StatelessWidget {
  const AdminPanel({super.key, required this.child, this.title, this.action});

  final String? title;
  final Widget? action;
  final Widget child;

  @override
  Widget build(BuildContext context) => DoubleRuleFrame(title: title, action: action, child: child);
}

/// Đang tải hoặc lỗi kèm nút thử lại.
class LoadView extends StatelessWidget {
  const LoadView({super.key, this.error, required this.onRetry});

  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (error == null) return const Center(child: CircularProgressIndicator());
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 48, color: AdminColors.line),
            const SizedBox(height: 12),
            Text(
              error!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, color: AppPalette.muted),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Thử lại')),
          ],
        ),
      ),
    );
  }
}

String errorMessage(Object error) {
  return error is ApiException ? error.message : 'Không kết nối được máy chủ, vui lòng thử lại';
}
