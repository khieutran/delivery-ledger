import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/orders/data/assignment_repository.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

/// JSON thật của `GET /orders/assignees?dates=…&orderIds=…` (specs/014 contracts/api.md).
const _assigneesJson = [
  {
    'id': 'c1',
    'fullName': 'Lê Thị Lan',
    'phone': '0900000201',
    'orderCount': 1,
    'schedule': {'state': 'OK', 'missing': <Object>[]},
  },
  {
    'id': 'c2',
    'fullName': 'Trần Văn Minh',
    'phone': '0900000202',
    'orderCount': 0,
    'schedule': {
      'state': 'MISSING',
      'missing': [
        {'date': '2026-11-16', 'shift': 'AFTERNOON'},
      ],
    },
  },
  {
    'id': 'c3',
    'fullName': 'Phạm Thu Hà',
    'phone': '0900000203',
    'orderCount': 0,
    'schedule': {
      'state': 'UNREGISTERED',
      'missing': [
        {'date': '2026-11-16', 'shift': 'MORNING'},
        {'date': '2026-11-16', 'shift': 'AFTERNOON'},
      ],
    },
  },
  {'id': 'c4', 'fullName': 'Đỗ Văn Nam', 'phone': '0900000204', 'orderCount': 0, 'schedule': null},
];

class _Api implements ApiClient {
  @override
  void Function()? onUnauthorized;
  final paths = <String>[];

  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    paths.add(path);
    return _assigneesJson;
  }
}

void main() {
  test('đọc nhãn lịch từ JSON thật và gửi kèm mã đơn đang chọn', () async {
    final api = _Api();
    final repository = AssignmentRepository(api: api, token: () => 't');
    final people = await repository.assignees([DateTime(2026, 11, 16)], orderIds: ['o1', 'o2']);
    expect(api.paths.single, '/orders/assignees?dates=2026-11-16&orderIds=o1,o2');

    expect(people[0].schedule!.state, ScheduleState.ok);
    expect(people[0].schedule!.reason, isNull);
    expect(people[1].schedule!.state, ScheduleState.missing);
    expect(people[1].schedule!.reason, 'Không đăng ký ca chiều 16/11');
    expect(people[2].schedule!.state, ScheduleState.unregistered);
    expect(people[2].schedule!.reason, 'Sửa lịch ở mục Lịch làm việc để chia');
    expect(people[3].schedule, isNull);
  });

  test('không chọn đơn thì không gửi orderIds', () async {
    final api = _Api();
    await AssignmentRepository(api: api, token: () => 't').assignees([DateTime(2026, 11, 16)]);
    expect(api.paths.single, '/orders/assignees?dates=2026-11-16');
  });

  test('lý do thiếu lịch gom nhiều ngày, ca và đơn không giờ', () {
    const schedule = AssigneeSchedule(
      state: ScheduleState.missing,
      missing: [
        (date: '2026-11-16', shift: 'MORNING'),
        (date: '2026-11-16', shift: 'AFTERNOON'),
        (date: '2026-11-17', shift: 'DAY'),
      ],
    );
    expect(schedule.reason, 'Không đăng ký ca sáng, ca chiều 16/11; không có ca nào 17/11');
  });
}
