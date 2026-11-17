import {
  announcementPosted,
  ordersAssigned,
  orderCancelled,
  orderChanged,
  orderUnassigned,
  scheduleChanged,
  scheduleReminder,
} from './messages';

const order = { id: 'o1', code: 'DH000012', customerName: 'chị Lan', ceremonyDate: '2026-11-12' };

describe('push messages', () => {
  it('groups assigned orders into one message with the earliest day and up to three districts', () => {
    const message = ordersAssigned([
      { ceremonyDate: '2026-11-13', district: 'Quận 7' },
      { ceremonyDate: '2026-11-12', district: 'Thủ Đức' },
      { ceremonyDate: '2026-11-12', district: 'Thủ Đức' },
      { ceremonyDate: '2026-11-14', district: 'Quận 1' },
      { ceremonyDate: '2026-11-14', district: 'Gò Vấp' },
    ]);
    expect(message).toEqual({
      kind: 'ORDERS_ASSIGNED',
      title: 'Có 5 đơn mới',
      body: 'Ngày 12/11: Thủ Đức, Quận 7, Quận 1…',
      data: { route: 'orders?date=2026-11-12', date: '2026-11-12' },
    });
  });

  it('does not add an ellipsis for three districts or fewer', () => {
    expect(ordersAssigned([{ ceremonyDate: '2026-11-12', district: 'Thủ Đức' }]).body).toBe('Ngày 12/11: Thủ Đức');
    expect(ordersAssigned([{ ceremonyDate: '2026-11-12', district: 'Thủ Đức' }]).title).toBe('Có 1 đơn mới');
  });

  it('describes an order taken back, cancelled or changed', () => {
    expect(orderUnassigned(order)).toEqual({
      kind: 'ORDER_UNASSIGNED',
      title: 'Đơn DH000012 đã được chuyển',
      body: 'chị Lan · 12/11',
      data: { route: 'orders', orderId: 'o1' },
    });
    expect(orderCancelled(order)).toEqual({
      kind: 'ORDER_CANCELLED',
      title: 'Đơn DH000012 đã hủy',
      body: 'chị Lan · 12/11',
      data: { route: 'orders', orderId: 'o1' },
    });
    expect(orderChanged(order)).toEqual({
      kind: 'ORDER_CHANGED',
      title: 'Đơn DH000012 đổi thông tin',
      body: 'Ngày giờ hoặc địa chỉ mới, mở để xem',
      data: { route: 'order/o1', orderId: 'o1' },
    });
  });

  it('announces a company notice with its title and a route to open it (specs/013 FR-014)', () => {
    expect(announcementPosted({ id: 'a1', title: 'Từ 20/11 nhận hàng lúc 7:00' })).toEqual({
      kind: 'ANNOUNCEMENT',
      title: 'Thông báo mới',
      body: 'Từ 20/11 nhận hàng lúc 7:00',
      data: { route: 'announcement/a1', announcementId: 'a1' },
    });
  });

  it('reminds to register next week and opens that week (specs/014 FR-010)', () => {
    expect(scheduleReminder('2026-11-16')).toEqual({
      kind: 'SCHEDULE_REMINDER',
      title: 'Đăng ký lịch tuần sau',
      body: 'Tuần 16/11–22/11, đăng ký trước 12:00 hôm nay',
      data: { route: 'schedule?week=2026-11-16', week: '2026-11-16' },
    });
  });

  it('tells the courier the manager changed a day or filled the week (specs/014 FR-011)', () => {
    expect(scheduleChanged({ weekStart: '2026-11-16', date: '2026-11-18' })).toEqual({
      kind: 'SCHEDULE_CHANGED',
      title: 'Lịch làm việc đã được điều chỉnh',
      body: 'Quản lý sửa lịch ngày 18/11',
      data: { route: 'schedule?week=2026-11-16', week: '2026-11-16' },
    });
    expect(scheduleChanged({ weekStart: '2026-11-16' }).body).toBe('Quản lý điền lịch tuần 16/11–22/11');
  });
});
