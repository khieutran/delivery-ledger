import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import 'gradient_header.dart';

/// Đầu màn con: nút quay lại, tiêu đề serif, dòng phụ (bản mẫu specs/013).
class SubHeader extends StatelessWidget {
  const SubHeader({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => GradientHeader(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          tooltip: 'Quay lại',
          color: Colors.white,
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: brandSerif(fontSize: 28, color: Colors.white, height: 1.15)),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(subtitle!, style: const TextStyle(color: Colors.white, fontSize: 14)),
                ],
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// Dòng báo mất mạng dùng chung cho các màn tra cứu: "Chưa có mạng · số liệu lúc HH:mm".
class OfflineNotice extends StatelessWidget {
  const OfflineNotice({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(color: AppPalette.noticeSurface, borderRadius: BorderRadius.circular(12)),
    child: Text(text, style: const TextStyle(color: AppPalette.noticeText)),
  );
}
