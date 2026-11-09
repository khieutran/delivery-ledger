/// Đường link Google Maps mở sẵn điểm đi và điểm đến (Maps URLs, không cần khóa, không tốn phí).
library;

const _city = 'TP. Hồ Chí Minh';

/// Số điểm dừng mỗi phần khi mở cả tuyến trong app Google Maps (giới hạn của Maps là 9).
const defaultMaxWaypoints = 8;

/// Chuỗi địa chỉ đưa vào bản đồ: địa chỉ, quận/huyện, thành phố.
String mapsAddress(String address, String district) =>
    [address.trim(), district.trim(), _city].where((part) => part.isNotEmpty).join(', ');

/// Một chặng. Không có điểm đi thì Maps lấy vị trí hiện tại của máy.
Uri legUri({String? origin, required String destination}) => _dir(origin: origin, destination: destination);

/// Cả tuyến qua [points] (điểm đầu là điểm đi), chia nhiều phần nếu quá [maxWaypoints] điểm dừng.
/// Trả null khi chưa đủ hai điểm.
List<Uri>? wholeRouteUris(List<String> points, {int maxWaypoints = defaultMaxWaypoints}) {
  if (points.length < 2) return null;
  final parts = <Uri>[];
  var start = 0;
  while (start < points.length - 1) {
    final end = (start + maxWaypoints + 1).clamp(0, points.length - 1);
    parts.add(_dir(origin: points[start], destination: points[end], waypoints: points.sublist(start + 1, end)));
    start = end;
  }
  return parts;
}

Uri _dir({String? origin, required String destination, List<String> waypoints = const []}) {
  // Dấu | ngăn cách điểm dừng nên không được nằm trong một địa chỉ.
  String clean(String value) => value.replaceAll('|', '/').trim();
  return Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    if (origin != null && origin.trim().isNotEmpty) 'origin': clean(origin),
    'destination': clean(destination),
    if (waypoints.isNotEmpty) 'waypoints': waypoints.map(clean).join('|'),
    'travelmode': 'two-wheeler',
  });
}
