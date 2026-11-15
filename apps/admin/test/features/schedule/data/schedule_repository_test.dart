import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/schedule/data/schedule_repository.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

/// JSON thật của `GET /schedules` (specs/014-work-schedule/contracts/api.md).
/// An làm cả hai ca từ thứ Hai tới thứ Bảy, có đơn ca chiều thứ Tư; Bình nghỉ thứ Ba, chỉ ca sáng cuối tuần;
/// Chi chưa đăng ký. Chiều Chủ nhật không có ai.
Map<String, dynamic> managerWeekJson({String weekStart = '2026-11-16', bool chiRegistered = false}) {
  final start = DateTime.parse('${weekStart}T00:00:00Z');
  String date(int index) => start.add(Duration(days: index)).toIso8601String().substring(0, 10);
  Map<String, dynamic> day(
    int index,
    bool morning,
    bool afternoon, {
    String note = '',
    List<String> afternoonOrders = const [],
  }) => {
    'date': date(index),
    'morning': morning,
    'afternoon': afternoon,
    'note': note,
    'orders': {'morning': <String>[], 'afternoon': afternoonOrders},
  };
  final couriers = [
    {
      'id': 'u-an',
      'fullName': 'Nhân Viên Mẫu An',
      'phone': '0900000022',
      'submittedAt': '2026-11-14T13:30:00.000Z',
      'days': [
        for (var i = 0; i < 7; i++)
          day(
            i,
            i != 6,
            i != 6,
            note: i == 2 ? 'Chiều về trước 17:00' : '',
            afternoonOrders: i == 2 ? ['DH000160'] : const [],
          ),
      ],
    },
    {
      'id': 'u-binh',
      'fullName': 'Nhân Viên Mẫu Bình',
      'phone': '0900000023',
      'submittedAt': '2026-11-14T14:00:00.000Z',
      'days': [for (var i = 0; i < 7; i++) day(i, i != 1, i != 1 && i < 5, note: i == 1 ? 'Nghỉ' : '')],
    },
    {
      'id': 'u-chi',
      'fullName': 'Nhân Viên Mẫu Chi',
      'phone': '0900000024',
      'submittedAt': chiRegistered ? '2026-11-15T03:00:00.000Z' : null,
      'days': [for (var i = 0; i < 7; i++) day(i, chiRegistered, chiRegistered)],
    },
  ];
  return {
    'weekStart': weekStart,
    'couriers': couriers,
    'totals': [
      for (var i = 0; i < 7; i++)
        {
          'date': date(i),
          'morning': couriers.where((c) => ((c['days'] as List)[i] as Map)['morning'] == true).length,
          'afternoon': couriers.where((c) => ((c['days'] as List)[i] as Map)['afternoon'] == true).length,
        },
    ],
  };
}

class _Api implements ApiClient {
  @override
  void Function()? onUnauthorized;
  final sent = <(String, String, Object?)>[];

  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    sent.add((method, path, body));
    return managerWeekJson();
  }
}

void main() {
  test('đọc lịch tuần từ JSON thật', () async {
    final api = _Api();
    final week = await ScheduleRepository(api: api, token: () => 't').week('2026-11-16');
    expect(api.sent.single.$2, '/schedules?week=2026-11-16');
    expect(week.couriers.map((c) => c.fullName), ['Nhân Viên Mẫu An', 'Nhân Viên Mẫu Bình', 'Nhân Viên Mẫu Chi']);
    expect(week.couriers.first.days[2].note, 'Chiều về trước 17:00');
    expect(week.couriers.first.days[2].afternoonOrders, ['DH000160']);
    expect(week.couriers.last.submittedAt, isNull);
    expect(week.totals[1].morning, 1);
    expect(week.totals[6].afternoon, 0);
  });

  test('sửa một ngày và điền nhanh gọi đúng route', () async {
    final api = _Api();
    final repository = ScheduleRepository(api: api, token: () => 't');
    await repository.saveDay('u-an', '2026-11-18', morning: true, afternoon: false, note: 'Đi sớm');
    await repository.fill('u-chi', '2026-11-16');
    expect(
      [for (final call in api.sent) '${call.$1} ${call.$2}'],
      ['PUT /schedules/u-an/days/2026-11-18', 'POST /schedules/u-chi/fill'],
    );
    expect(api.sent[0].$3, {'morning': true, 'afternoon': false, 'note': 'Đi sớm'});
    expect(api.sent[1].$3, {'weekStart': '2026-11-16'});
  });
}
