import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../shared/widgets/sub_header.dart';
import '../../data/catalog_models.dart';

/// Màn gói: hàng chuẩn của gói (specs/013 US4). Mở từ danh mục, hoặc từ đơn với hàng chuẩn đã chụp
/// lúc tạo đơn ([fromOrder]), kể cả khi gói đã ngưng bán.
class PackageScreen extends StatelessWidget {
  const PackageScreen({
    super.key,
    required this.name,
    required this.priceVnd,
    required this.items,
    this.fromOrder = false,
  });

  final String name;
  final int priceVnd;
  final List<PackageItemInfo> items;
  final bool fromOrder;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        SubHeader(title: name, subtitle: '${Vnd.format(priceVnd)} · ${items.length} món chuẩn'),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Container(
            key: const Key('package-items'),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            decoration: BoxDecoration(color: AppPalette.surface, borderRadius: BorderRadius.circular(18)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Hàng chuẩn', style: brandSerif(fontSize: 22, color: AppPalette.ink)),
                if (fromOrder)
                  const Text(
                    'Hàng chuẩn lúc tạo đơn',
                    key: Key('package-from-order'),
                    style: TextStyle(fontSize: 13.5, color: AppPalette.muted),
                  ),
                const SizedBox(height: 4),
                if (items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Gói này chưa có hàng chuẩn', style: TextStyle(color: AppPalette.muted)),
                  ),
                for (final (index, item) in items.indexed)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      border: index == 0 ? null : const Border(top: BorderSide(color: Color(0xFFD5E3EE))),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                item.name,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: AppPalette.ink,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              '${item.quantity} ${item.unit}'.trim(),
                              style: const TextStyle(fontSize: 16, color: AppPalette.ink),
                            ),
                          ],
                        ),
                        if (item.note.isNotEmpty)
                          Text(item.note, style: const TextStyle(fontSize: 14, color: AppPalette.muted)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: AppPalette.noticeSurface, borderRadius: BorderRadius.circular(12)),
            child: const Text(
              'Khách có thể đặt thêm hoặc bớt món. Hàng cần mang của từng đơn xem ở chi tiết đơn.',
              style: TextStyle(color: AppPalette.noticeText, fontSize: 14.5, height: 1.4),
            ),
          ),
        ),
      ],
    ),
  );
}
