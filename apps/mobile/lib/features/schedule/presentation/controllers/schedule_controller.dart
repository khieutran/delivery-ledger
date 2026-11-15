import 'package:flutter/foundation.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../data/schedule_cache.dart';
import '../../data/schedule_models.dart';
import '../../data/schedule_repository.dart';

enum Shift { morning, afternoon }

/// Lịch làm việc của nhân viên (specs/014 US1): xem tuần này, tuần sau; đổi ca, ghi chú rồi gửi.
/// Gửi cần có mạng vì giờ khóa do máy chủ quyết (research R7).
class ScheduleController extends ChangeNotifier {
  ScheduleController({required this.repository, required this.cache, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final ScheduleRepository repository;
  final ScheduleCache cache;
  final DateTime Function() _now;

  WeekSchedule? _saved;
  WeekSchedule? _draft;
  DateTime? _offlineAt;
  Object? _error;
  bool _loading = false;
  bool _sending = false;
  String? _nextWeekStart;

  /// Lịch đang hiện (bản đang sửa nếu có).
  WeekSchedule? get week => _draft ?? _saved;
  DateTime? get offlineAt => _offlineAt;
  Object? get error => _error;
  bool get loading => _loading;
  bool get sending => _sending;

  /// Có thay đổi chưa gửi.
  bool get dirty => _draft != null;

  String? get nextWeekStart => _nextWeekStart;
  String? get thisWeekStart => _nextWeekStart == null ? null : _shift(_nextWeekStart!, -7);

  static String _shift(String day, int days) =>
      DateTime.parse('${day}T00:00:00Z').add(Duration(days: days)).toIso8601String().substring(0, 10);

  /// Ngày đã khóa: theo máy chủ lúc tải, hoặc đã qua giờ khóa tính theo đồng hồ máy.
  bool isLocked(ScheduleDay day) => day.locked || !_now().isBefore(day.lockedAt);

  /// Tải tuần; không truyền thì tuần kế tiếp. Mất mạng thì dùng bản lưu.
  Future<void> load([String? weekStart]) async {
    _loading = true;
    notifyListeners();
    try {
      final json = await repository.week(weekStart);
      await cache.put(json);
      final week = WeekSchedule.fromJson(json);
      if (weekStart == null) {
        _nextWeekStart = week.weekStart;
        await cache.rememberNextWeek(week.weekStart);
      }
      _saved = week;
      _draft = null;
      _offlineAt = null;
      _error = null;
    } on ConnectionException catch (error) {
      final start = weekStart ?? cache.nextWeekStart;
      final saved = start == null ? null : cache.week(start);
      if (saved == null) {
        _error = error;
      } else {
        _nextWeekStart ??= cache.nextWeekStart;
        _saved = saved.week;
        _draft = null;
        _offlineAt = saved.fetchedAt;
        _error = null;
      }
    } on Exception catch (error) {
      _error = error;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> select(String weekStart) => load(weekStart == _nextWeekStart ? null : weekStart);

  ScheduleDay? _day(String date) => week?.days.where((day) => day.date == date).firstOrNull;

  void _replace(String date, ScheduleDay Function(ScheduleDay day) change) {
    final current = week!;
    _draft = current.withDays([for (final day in current.days) day.date == date ? change(day) : day]);
    notifyListeners();
  }

  /// Bật/tắt một ca. Trả lời báo khi không đổi được (ngày khóa, ca đã có đơn), null khi đổi được.
  String? toggle(String date, Shift shift) {
    final day = _day(date);
    if (day == null) return null;
    if (isLocked(day)) return 'Ngày này đã khóa. Muốn đổi, báo quản lý.';
    final on = shift == Shift.morning ? day.morning : day.afternoon;
    final orders = shift == Shift.morning ? day.morningOrders : day.afternoonOrders;
    if (on && orders.isNotEmpty) return 'Đã có đơn ${orders.join(', ')} ca này. Báo quản lý để chia lại.';
    _replace(date, (day) => shift == Shift.morning ? day.copyWith(morning: !on) : day.copyWith(afternoon: !on));
    return null;
  }

  void setNote(String date, String note) {
    final day = _day(date);
    if (day == null || isLocked(day) || day.note == note) return;
    _replace(date, (day) => day.copyWith(note: note));
  }

  /// "Chọn cả tuần" / "Nghỉ cả tuần": chỉ ngày chưa khóa; không bỏ ca đang có đơn.
  void fillAll(bool on) {
    final current = week;
    if (current == null) return;
    _draft = current.withDays([
      for (final day in current.days)
        if (isLocked(day))
          day
        else
          day.copyWith(
            morning: on || day.morningOrders.isNotEmpty && day.morning,
            afternoon: on || day.afternoonOrders.isNotEmpty && day.afternoon,
          ),
    ]);
    notifyListeners();
  }

  /// Gửi lịch; trả lời báo cho người dùng.
  Future<String> send() async {
    final current = week;
    if (current == null) return 'Chưa tải được lịch';
    _sending = true;
    notifyListeners();
    try {
      final json = await repository.save(current);
      await cache.put(json);
      _saved = WeekSchedule.fromJson(json);
      _draft = null;
      _offlineAt = null;
      return 'Đã gửi lịch, có hiệu lực ngay';
    } on ConnectionException {
      return 'Cần có mạng để gửi lịch';
    } on ApiException catch (error) {
      if (error.code == 'SCHEDULE_STALE') {
        await load(current.weekStart == _nextWeekStart ? null : current.weekStart);
      }
      return error.message;
    } finally {
      _sending = false;
      notifyListeners();
    }
  }

  Future<void> clear() async {
    await cache.clear();
    _saved = null;
    _draft = null;
    _offlineAt = null;
    _error = null;
    _nextWeekStart = null;
    notifyListeners();
  }
}
