import 'package:flutter/foundation.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../data/income_cache.dart';
import '../../data/income_models.dart';
import '../../data/income_repository.dart';

/// `YYYY-MM-DD` của [date] (lấy năm, tháng, ngày như đã cho, không đổi múi giờ).
String dayKey(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

/// Tab Thu nhập (specs/012): ngày, tháng đang xem; tải từ máy chủ, mất mạng thì dùng bản lưu.
class IncomeController extends ChangeNotifier {
  IncomeController({required this.repository, required this.cache, DateTime Function()? now})
    : _now = now ?? DateTime.now {
    selectedDay = today;
    selectedMonth = DateTime(today.year, today.month);
  }

  final IncomeRepository repository;
  final IncomeCache cache;
  final DateTime Function() _now;

  /// Hôm nay theo giờ Việt Nam (máy chủ cũng tính ngày theo giờ Việt Nam), không phụ thuộc múi giờ của máy.
  DateTime get today {
    final vn = _now().toUtc().add(const Duration(hours: 7));
    return DateTime(vn.year, vn.month, vn.day);
  }

  late DateTime selectedDay;
  late DateTime selectedMonth;
  IncomeDay? day;
  IncomeMonth? month;
  bool loadingDay = false, loadingMonth = false;

  /// Giờ tải của bản lưu đang hiện khi mất mạng; null khi số liệu vừa tải từ máy chủ.
  DateTime? dayOfflineAt, monthOfflineAt;
  String? dayError, monthError;

  bool get isToday => selectedDay == today;
  bool get canNextDay => selectedDay.isBefore(today);
  bool get canNextMonth => selectedMonth.isBefore(DateTime(today.year, today.month));

  Future<void> loadDay() async {
    final key = 'day:${dayKey(selectedDay)}';
    loadingDay = true;
    dayError = null;
    notifyListeners();
    try {
      final json = await repository.day(dayKey(selectedDay));
      await cache.put(key, json);
      day = IncomeDay.fromJson(json);
      dayOfflineAt = null;
    } on ConnectionException {
      final saved = cache.get(key);
      day = saved == null ? null : IncomeDay.fromJson(saved.json);
      dayOfflineAt = saved?.fetchedAt;
      if (saved == null) dayError = 'Chưa có mạng. Cần có mạng để xem thu nhập ngày này.';
    } on ApiException catch (exception) {
      dayError = exception.message;
    } finally {
      loadingDay = false;
      notifyListeners();
    }
  }

  Future<void> loadMonth() async {
    final value = '${selectedMonth.year}-${selectedMonth.month.toString().padLeft(2, '0')}';
    final key = 'month:$value';
    loadingMonth = true;
    monthError = null;
    notifyListeners();
    try {
      final json = await repository.month(value);
      await cache.put(key, json);
      month = IncomeMonth.fromJson(json);
      monthOfflineAt = null;
    } on ConnectionException {
      final saved = cache.get(key);
      month = saved == null ? null : IncomeMonth.fromJson(saved.json);
      monthOfflineAt = saved?.fetchedAt;
      if (saved == null) monthError = 'Chưa có mạng. Cần có mạng để xem thu nhập tháng này.';
    } on ApiException catch (exception) {
      monthError = exception.message;
    } finally {
      loadingMonth = false;
      notifyListeners();
    }
  }

  /// Lùi/tiến ngày, không quá hôm nay.
  Future<void> moveDay(int delta) {
    final next = DateTime(selectedDay.year, selectedDay.month, selectedDay.day + delta);
    if (next.isAfter(today)) return Future.value();
    return openDay(next);
  }

  Future<void> openDay(DateTime date) {
    selectedDay = DateTime(date.year, date.month, date.day);
    day = null;
    return loadDay();
  }

  /// Chọn tháng, không quá tháng hiện tại.
  Future<void> openMonth(int year, int monthNumber) {
    final target = DateTime(year, monthNumber);
    if (target.isAfter(DateTime(today.year, today.month))) return Future.value();
    selectedMonth = target;
    month = null;
    return loadMonth();
  }

  /// Sau khi chốt ca hoặc hoàn thành đơn: tải lại ngày và tháng đang xem.
  Future<void> refresh() => Future.wait([loadDay(), loadMonth()]);
}
