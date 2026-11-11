import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/maps_links.dart';

typedef MapsLauncher = Future<bool> Function(Uri uri);

/// Mở Google Maps (app nếu có, không thì trình duyệt).
Future<bool> openMaps(Uri uri) => launchUrl(uri, mode: LaunchMode.externalApplication);

/// Mở một liên kết bản đồ; không mở được thì báo.
Future<void> launchMaps(BuildContext context, Uri uri, {MapsLauncher? launch}) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    if (await (launch ?? openMaps)(uri)) return;
  } on Exception {
    // Báo lỗi bên dưới.
  }
  messenger.showSnackBar(const SnackBar(content: Text('Không mở được bản đồ.')));
}

/// Mở bản đồ cả tuyến: công ty (nếu có) rồi các [stops] theo thứ tự. Quá số điểm Google Maps nhận một lần
/// thì cho chọn từng phần, mỗi phần bắt đầu từ điểm cuối phần trước (FR-005 Phase 4).
Future<void> openWholeRoute(
  BuildContext context, {
  required String companyAddress,
  required List<String> stops,
  MapsLauncher? launch,
}) async {
  final company = companyAddress.trim();
  final points = [if (company.isNotEmpty) company, ...stops];
  if (points.isEmpty) return;
  final parts = wholeRouteUris(points);
  if (parts == null) return launchMaps(context, legUri(destination: points.single), launch: launch);
  if (parts.length == 1) return launchMaps(context, parts.single, launch: launch);
  final chosen = await showModalBottomSheet<Uri>(
    context: context,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            title: const Text('Xem cả tuyến'),
            subtitle: Text('Google Maps nhận tối đa $defaultMaxWaypoints điểm dừng mỗi lần, tuyến chia ${parts.length} phần.'),
          ),
          for (var index = 0; index < parts.length; index++)
            ListTile(
              key: Key('route-part-$index'),
              leading: const Icon(Icons.map_outlined),
              title: Text('Phần ${index + 1}'),
              subtitle: Text(_partLabel(index, stops.length, company.isNotEmpty)),
              onTap: () => Navigator.pop(context, parts[index]),
            ),
        ],
      ),
    ),
  );
  if (chosen != null && context.mounted) await launchMaps(context, chosen, launch: launch);
}

/// Phần thứ [index] đi từ đâu tới đơn nào, đánh số theo tuyến.
String _partLabel(int index, int stopCount, bool fromCompany) {
  final step = defaultMaxWaypoints + 1;
  final lastPoint = stopCount - (fromCompany ? 0 : 1);
  final start = index * step;
  final end = (start + step).clamp(0, lastPoint);
  int stopNumber(int point) => fromCompany ? point : point + 1;
  final from = start == 0 && fromCompany ? 'công ty' : 'đơn ${stopNumber(start)}';
  return 'Từ $from tới đơn ${stopNumber(end)}';
}
