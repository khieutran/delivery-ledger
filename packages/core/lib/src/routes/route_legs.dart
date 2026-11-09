/// Một điểm dừng của tuyến: một đơn với địa chỉ đầy đủ và giờ cúng `HH:mm` (có thể không có).
class RouteStop {
  const RouteStop({required this.id, required this.code, required this.address, this.time});

  final String id;
  final String code;
  final String address;
  final String? time;
}

/// Cảnh báo giữa hai đơn liền nhau.
enum LegWarning {
  /// Cách nhau dưới ngưỡng quản lý đặt.
  near,

  /// Đơn sau có giờ cúng sớm hơn đơn trước.
  outOfOrder,

  /// Hai đơn cùng địa chỉ, không cần đi.
  sameAddress,
}

/// Một chặng: từ công ty ([from] null) hoặc từ đơn trước, tới [to].
class RouteLeg {
  const RouteLeg({required this.from, required this.to, this.gapMinutes, this.warning});

  final RouteStop? from;
  final RouteStop to;

  /// Số phút giữa giờ cúng hai đầu chặng; null khi một đầu không có giờ hoặc là công ty.
  final int? gapMinutes;
  final LegWarning? warning;
}

final _time = RegExp(r'^(\d{1,2}):(\d{2})$');

int? _minutes(String? value) {
  final match = _time.firstMatch(value?.trim() ?? '');
  if (match == null) return null;
  final hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2)!);
  if (hour > 23 || minute > 59) return null;
  return hour * 60 + minute;
}

String _sameAddressKey(String address) => address.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// Các chặng của tuyến theo đúng thứ tự [stops]. Dùng chung cho app nhân viên và trang quản lý
/// để hai bên hiện cảnh báo giống nhau.
List<RouteLeg> routeLegs(List<RouteStop> stops, {required int nearMinutes}) {
  final legs = <RouteLeg>[];
  for (var index = 0; index < stops.length; index++) {
    final to = stops[index];
    if (index == 0) {
      legs.add(RouteLeg(from: null, to: to));
      continue;
    }
    final from = stops[index - 1];
    if (_sameAddressKey(from.address) == _sameAddressKey(to.address)) {
      legs.add(RouteLeg(from: from, to: to, warning: LegWarning.sameAddress));
      continue;
    }
    final start = _minutes(from.time);
    final end = _minutes(to.time);
    if (start == null || end == null) {
      legs.add(RouteLeg(from: from, to: to));
      continue;
    }
    final gap = end - start;
    final warning = gap < 0
        ? LegWarning.outOfOrder
        : gap < nearMinutes
        ? LegWarning.near
        : null;
    legs.add(RouteLeg(from: from, to: to, gapMinutes: gap, warning: warning));
  }
  return legs;
}

/// Dòng chặng ghi điểm đi và khoảng giờ, dùng chung cho app nhân viên và trang quản lý.
String legLabel(RouteLeg leg, {required String companyName}) {
  final from = leg.from;
  if (from == null) return companyName.trim().isEmpty ? 'Từ công ty' : 'Từ ${companyName.trim()}';
  final gap = leg.gapMinutes;
  if (gap == null) return 'Từ ${from.code}';
  return gap < 0 ? 'Từ ${from.code} · sớm hơn ${-gap} phút' : 'Từ ${from.code} · cách $gap phút';
}
