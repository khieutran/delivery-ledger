import 'courier_order.dart';
import 'maps_links.dart';

/// Điểm đi của một chặng: tên để hiện và địa chỉ đưa vào bản đồ (null thì Maps dùng vị trí của máy).
class LegOrigin {
  const LegOrigin({required this.label, this.address});

  final String label;
  final String? address;
}

/// Điểm đi cho thẻ ở mục Chờ liên hệ: đơn cuối của tuyến cùng ngày, tuyến trống thì công ty.
LegOrigin originForPending({
  required List<CourierOrder> routeStops,
  required String companyName,
  required String companyAddress,
}) {
  if (routeStops.isNotEmpty) {
    final last = routeStops.last;
    return LegOrigin(label: last.code, address: mapsAddress(last.address, last.district));
  }
  if (companyAddress.trim().isEmpty) return const LegOrigin(label: 'vị trí hiện tại');
  return LegOrigin(label: companyName.trim().isEmpty ? 'công ty' : companyName.trim(), address: companyAddress.trim());
}
