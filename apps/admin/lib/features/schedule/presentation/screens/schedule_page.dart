import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/admin_theme.dart';
import '../../../../shared/widgets/admin_panel.dart';
import '../../data/schedule_repository.dart';

const _weekdays = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
const _zero = Color(0xFFC62828);

DateTime _day(String date) => DateTime.parse('${date}T00:00:00Z');
String _iso(DateTime day) => day.toIso8601String().substring(0, 10);
String _dayMonth(String date) => '${_day(date).day}/${_day(date).month}';
String _label(String date) => '${_weekdays[_day(date).weekday - 1]} ${_dayMonth(date)}';

/// Thứ Hai của tuần chứa ngày đó.
String _monday(String date) => _iso(_day(date).subtract(Duration(days: _day(date).weekday - 1)));

/// Hôm nay theo giờ Việt Nam (+7), không theo múi giờ trình duyệt.
String _todayVn(DateTime now) => _iso(now.toUtc().add(const Duration(hours: 7)));

/// Lịch làm việc theo tuần: số người mỗi ca mỗi ngày; bấm ngày thấy tên người làm, sửa được (specs/014 US2).
class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key, required this.repository, this.now});

  final ScheduleRepository repository;

  /// Đồng hồ; test truyền vào để cố định.
  final DateTime Function()? now;

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  late String _weekStart;
  late String _selected;
  ManagerWeek? _week;
  String? _loadError;
  String? _editError;
  bool _editing = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final today = _todayVn((widget.now ?? DateTime.now)());
    _weekStart = _monday(today);
    _selected = today;
    _load();
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final week = await widget.repository.week(_weekStart);
      if (mounted) setState(() => _week = week);
    } on Exception catch (error) {
      if (mounted) setState(() => _loadError = errorMessage(error));
    }
  }

  void _moveWeek(int weeks) {
    final selectedIndex = _day(_selected).difference(_day(_weekStart)).inDays;
    setState(() {
      _weekStart = _iso(_day(_weekStart).add(Duration(days: 7 * weeks)));
      _selected = _iso(_day(_weekStart).add(Duration(days: selectedIndex)));
      _week = null;
      _editError = null;
    });
    _load();
  }

  /// Thông báo nhỏ nằm góc phải dưới để không che các hàng sửa lịch (quản lý sửa liên tiếp nhiều ca).
  void _toast(String text) {
    final width = MediaQuery.sizeOf(context).width;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.only(left: width > 500 ? width - 444 : 24, right: 24, bottom: 24),
        ),
      );
  }

  /// [held]: mã đơn đang giữ ca sắp bỏ, ghép vào lỗi `SHIFT_HAS_ORDERS` để quản lý biết đơn nào cần chia lại.
  Future<void> _run(Future<ManagerWeek> Function() action, String done, {List<String> held = const []}) async {
    setState(() {
      _saving = true;
      _editError = null;
    });
    try {
      final week = await action();
      if (!mounted) return;
      setState(() => _week = week);
      _toast(done);
    } on ApiException catch (error) {
      final orders = error.code == 'SHIFT_HAS_ORDERS' && held.isNotEmpty ? ': ${held.join(', ')}' : '';
      if (mounted) setState(() => _editError = '${error.message}$orders');
    } on Exception catch (error) {
      if (mounted) setState(() => _editError = errorMessage(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _save(CourierWeek courier, CourierDay day, {bool? morning, bool? afternoon, String? note}) => _run(
    () => widget.repository.saveDay(
      courier.id,
      day.date,
      morning: morning ?? day.morning,
      afternoon: afternoon ?? day.afternoon,
      note: note ?? day.note,
    ),
    'Đã lưu lịch ${_label(day.date)} của ${courier.fullName}; nhân viên nhận thông báo',
    held: [
      if (morning == false && day.morning) ...day.morningOrders,
      if (afternoon == false && day.afternoon) ...day.afternoonOrders,
    ],
  );

  Future<void> _fill(CourierWeek courier) => _run(
    () => widget.repository.fill(courier.id, _weekStart),
    'Đã điền đủ 2 ca cả tuần cho ${courier.fullName}; nhân viên nhận thông báo',
  );

  Widget _weekBar(ManagerWeek week) {
    final unregistered = [
      for (final courier in week.couriers)
        if (!courier.registered) courier.fullName,
    ];
    final end = _iso(_day(_weekStart).add(const Duration(days: 6)));
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 6,
      children: [
        IconButton.outlined(
          tooltip: 'Tuần trước',
          onPressed: () => _moveWeek(-1),
          icon: const Icon(Icons.chevron_left),
        ),
        Text(
          'Tuần ${_dayMonth(_weekStart)}–${_dayMonth(end)}',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AdminColors.lamDeep),
        ),
        IconButton.outlined(tooltip: 'Tuần sau', onPressed: () => _moveWeek(1), icon: const Icon(Icons.chevron_right)),
        const SizedBox(width: 12),
        Text(
          unregistered.isEmpty ? 'Mọi người đã đăng ký' : 'Chưa đăng ký tuần này: ${unregistered.join(', ')}',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: unregistered.isEmpty ? FontWeight.w400 : FontWeight.w600,
            color: unregistered.isEmpty ? AdminColors.muted : const Color(0xFF9A5B00),
          ),
        ),
      ],
    );
  }

  Widget _count(String label, int value) => Row(
    children: [
      Expanded(
        child: Text(label, style: const TextStyle(fontSize: 12.5, color: AdminColors.ink)),
      ),
      Text(
        '$value',
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: value == 0 ? _zero : AdminColors.ink),
      ),
    ],
  );

  Widget _dayTile(DayTotal total) {
    final selected = total.date == _selected;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Material(
          color: selected ? const Color(0xFFFBF8F1) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: selected ? AdminColors.lam : const Color(0xFFE3DCCB), width: selected ? 2 : 1),
          ),
          child: InkWell(
            key: Key('schedule-day-${total.date}'),
            borderRadius: BorderRadius.circular(10),
            onTap: () => setState(() {
              _selected = total.date;
              _editError = null;
            }),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _weekdays[_day(total.date).weekday - 1],
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AdminColors.lamDeep),
                  ),
                  Text(_dayMonth(total.date), style: const TextStyle(fontSize: 12, color: AdminColors.muted)),
                  const SizedBox(height: 6),
                  _count('Ca sáng', total.morning),
                  _count('Ca chiều', total.afternoon),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _person(CourierWeek courier, CourierDay day, List<String> orders) {
    // Chữ đầu của tên gọi (từ cuối của họ tên).
    final initial = courier.fullName.trim().split(' ').last.characters.first.toUpperCase();
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFF0EADC)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: const Color(0xFFEEF2FB),
            child: Text(
              initial,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AdminColors.lam),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(courier.fullName, style: const TextStyle(fontSize: 14)),
                if (day.note.isNotEmpty) Text(day.note, style: const TextStyle(fontSize: 12, color: AdminColors.muted)),
              ],
            ),
          ),
          if (orders.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: const Color(0xFFFFF3E0), borderRadius: BorderRadius.circular(5)),
              child: Text(
                'có đơn ${orders.join(', ')}',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFFB7791F)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _shiftColumn(ManagerWeek week, int index, bool morning) {
    final people = [
      for (final courier in week.couriers)
        if (morning ? courier.days[index].morning : courier.days[index].afternoon) courier,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                morning ? 'Ca sáng' : 'Ca chiều',
                style: const TextStyle(fontWeight: FontWeight.w700, color: AdminColors.lamDeep),
              ),
            ),
            Text(
              '${morning ? 'trước 12:00' : 'từ 12:00'} · ${people.length} người',
              style: const TextStyle(fontSize: 12, color: AdminColors.muted),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (people.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Text('Chưa có ai', style: TextStyle(color: _zero)),
          ),
        for (final courier in people)
          _person(
            courier,
            courier.days[index],
            morning ? courier.days[index].morningOrders : courier.days[index].afternoonOrders,
          ),
      ],
    );
  }

  Widget _toggle(String key, String label, bool on, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(right: 6),
    child: on
        ? FilledButton(key: Key(key), onPressed: _saving ? null : onTap, child: Text(label))
        : OutlinedButton(key: Key(key), onPressed: _saving ? null : onTap, child: Text(label)),
  );

  Widget _editRow(CourierWeek courier, int index) {
    final day = courier.days[index];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFF0EADC))),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10,
        runSpacing: 6,
        children: [
          SizedBox(
            width: 220,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(courier.fullName, style: const TextStyle(fontSize: 13.5)),
                if (!courier.registered)
                  const Text('chưa đăng ký tuần này', style: TextStyle(fontSize: 12, color: Color(0xFF9A5B00))),
              ],
            ),
          ),
          // Giữ chỗ cố định để nút ca của mọi hàng thẳng cột.
          SizedBox(
            width: 236,
            child: courier.registered
                ? null
                : Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      key: Key('fill-${courier.id}'),
                      onPressed: _saving ? null : () => _fill(courier),
                      child: const Text('Điền nhanh: đủ 2 ca cả tuần'),
                    ),
                  ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _toggle(
                'edit-${courier.id}-morning',
                'Ca sáng',
                day.morning,
                () => _save(courier, day, morning: !day.morning),
              ),
              _toggle(
                'edit-${courier.id}-afternoon',
                'Ca chiều',
                day.afternoon,
                () => _save(courier, day, afternoon: !day.afternoon),
              ),
            ],
          ),
          SizedBox(
            width: 240,
            child: TextFormField(
              key: Key('edit-${courier.id}-note-${day.date}'),
              initialValue: day.note,
              maxLength: 200,
              decoration: const InputDecoration(hintText: 'Ghi chú', isDense: true, counterText: ''),
              onFieldSubmitted: (value) => _save(courier, day, note: value.trim()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detail(ManagerWeek week) {
    final index = _day(_selected).difference(_day(week.weekStart)).inDays.clamp(0, 6);
    final date = week.totals[index].date;
    final off = [
      for (final courier in week.couriers)
        if (courier.registered && courier.days[index].off)
          courier.days[index].note.isEmpty ? courier.fullName : '${courier.fullName} · ${courier.days[index].note}',
    ];
    final unregistered = [
      for (final courier in week.couriers)
        if (!courier.registered) courier.fullName,
    ];
    return AdminPanel(
      title: _label(date),
      child: Column(
        key: const Key('schedule-detail'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = [_shiftColumn(week, index, true), _shiftColumn(week, index, false)];
              if (constraints.maxWidth < 560) {
                return Column(children: [columns[0], const SizedBox(height: 12), columns[1]]);
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: columns[0]),
                  const SizedBox(width: 14),
                  Expanded(child: columns[1]),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          Text(
            off.isEmpty ? 'Nghỉ: không ai' : 'Nghỉ: ${off.join(', ')}',
            style: const TextStyle(fontSize: 13.5, color: AdminColors.ink),
          ),
          const SizedBox(height: 2),
          Text(
            unregistered.isEmpty ? 'Chưa đăng ký: không ai' : 'Chưa đăng ký: ${unregistered.join(', ')}',
            style: const TextStyle(fontSize: 13.5, color: AdminColors.ink),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('schedule-edit-toggle'),
              onPressed: () => setState(() => _editing = !_editing),
              icon: Icon(_editing ? Icons.expand_less : Icons.expand_more),
              label: const Text('Sửa lịch ngày này (sửa được cả ngày đã khóa với nhân viên)'),
            ),
          ),
          if (_editing) ...[
            for (final courier in week.couriers) _editRow(courier, index),
            if (_editError != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(_editError!, style: const TextStyle(color: _zero)),
              ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final week = _week;
    return ListView(
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        const PageHeader(
          title: 'Lịch làm việc',
          subtitle:
              'Nhân viên tự đăng ký ca sáng, ca chiều; mỗi ngày khóa với nhân viên lúc 12:00 hôm trước. '
              'Quản lý sửa được mọi lúc; mỗi lần sửa, nhân viên được báo qua app.',
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: week == null
              ? SizedBox(
                  height: 300,
                  child: LoadView(error: _loadError, onRetry: _load),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _weekBar(week),
                    const SizedBox(height: 12),
                    Row(children: [for (final total in week.totals) _dayTile(total)]),
                    const SizedBox(height: 16),
                    _detail(week),
                  ],
                ),
        ),
      ],
    );
  }
}
