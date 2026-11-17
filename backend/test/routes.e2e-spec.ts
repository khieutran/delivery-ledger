import { randomUUID } from 'node:crypto';
import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, loginToken } from './support/api';
import { testPool } from './support/db';
import { insertOrders } from './support/orders';
import { giveFullSchedule } from './support/schedules';

const pool = testPool();
const ADMIN_PHONE = '0900000936';
const A_PHONE = '0900000937';
const B_PHONE = '0900000938';
const DAY = '2026-11-12';

describe('daily route', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let adminToken = '';
  let aToken = '';
  let bToken = '';
  let adminId = '';
  let courierA = '';
  let courierB = '';
  const admin = () => apiCaller(server.url, () => adminToken);
  const a = () => apiCaller(server.url, () => aToken);
  const b = () => apiCaller(server.url, () => bToken);

  beforeAll(async () => {
    server = await startServer();
  });
  afterAll(async () => {
    await server?.stop();
    try {
      await pool.query('TRUNCATE routes');
      await pool.query("UPDATE company_settings SET name = '', address = '', near_minutes = 60, updated_by_id = NULL");
      await clearOrderTestData();
    } finally {
      await pool.end();
    }
  });
  beforeEach(async () => {
    await pool.query('TRUNCATE routes');
    await clearOrderTestData();
    await clearAuthTestData();
    adminId = await createAuthUser({ phone: ADMIN_PHONE, role: 'ADMIN' });
    courierA = await createAuthUser({ phone: A_PHONE, role: 'COURIER' });
    await giveFullSchedule(courierA);
    courierB = await createAuthUser({ phone: B_PHONE, role: 'COURIER' });
    await giveFullSchedule(courierB);
    adminToken = await loginToken(server.url, ADMIN_PHONE, 'ADMIN_WEB');
    aToken = await loginToken(server.url, A_PHONE, 'COURIER_APP');
    bToken = await loginToken(server.url, B_PHONE, 'COURIER_APP');
    await admin()('PUT', '/settings', { name: 'Công ty Mẫu', address: '1 Nguyễn Huệ, Quận 1', nearMinutes: 60 });
  });

  async function assign(ids: string[], to = courierA): Promise<void> {
    expect((await admin()('POST', '/orders/assign', { orderIds: ids, assigneeId: to })).status).toBe(200);
  }
  /** Nhân viên bấm Đã liên hệ lúc [minute] phút sau mốc, theo thứ tự đó là thứ tự đồng ý. */
  async function agree(id: string, minute: number, who = a, result = 'REACHED'): Promise<void> {
    const response = await who()('POST', `/me/orders/${id}/contacts`, {
      clientId: randomUUID(),
      result,
      phone: '0900000911',
      recordedAt: new Date(Date.UTC(2026, 10, 11, 2, minute)).toISOString(),
    });
    expect(response.status).toBe(201);
  }
  const names = (route: { stops: { customerName: string }[] }) => route.stops.map((stop) => stop.customerName);

  it('holds only orders the courier agreed to, in the order they were agreed', async () => {
    const ids = await insertOrders(adminId, [
      { name: 'chiều', date: DAY, time: '14:00' },
      { name: 'sáng', date: DAY, time: '09:00' },
      { name: 'chưa liên hệ', date: DAY, time: '08:00' },
      { name: 'chưa gọi được', date: DAY, time: '10:00' },
      { name: 'ngày khác', date: '2026-11-13', time: '08:00' },
    ]);
    await assign(ids);
    const [afternoon, morning, , missed, otherDay] = ids;
    await agree(afternoon, 1);
    await agree(morning, 2);
    await agree(missed, 3, a, 'NOT_REACHED');
    await agree(otherDay, 4);

    const response = await a()('GET', `/me/route?day=${DAY}`);

    expect(response.status).toBe(200);
    expect(names(response.body)).toEqual(['chiều', 'sáng']);
    expect(response.body).toMatchObject({
      day: DAY,
      company: { name: 'Công ty Mẫu', address: '1 Nguyễn Huệ, Quận 1' },
      nearMinutes: 60,
      status: 'UNCONFIRMED',
      confirmedAt: null,
      reasons: [],
    });
    // Phase 6: nhân viên thu tiền nên thấy giá và còn phải thu (specs/011 US1 kịch bản 4).
    expect(response.body.stops[0]).toMatchObject({ priceVnd: 1990000, dueVnd: 1990000, completion: null });
  });

  it('keeps orders that are on the way or arrived on the route and lets the courier confirm them', async () => {
    const [arrived, onTheWay, agreed] = await insertOrders(adminId, [
      { name: 'đã tới', date: DAY, time: '08:00' },
      { name: 'đang tới', date: DAY, time: '09:00' },
      { name: 'đã liên hệ', date: DAY, time: '10:00' },
    ]);
    await assign([arrived, onTheWay, agreed]);
    for (const [index, id] of [arrived, onTheWay, agreed].entries()) await agree(id, index);
    await pool.query("UPDATE orders SET status = 'ARRIVED' WHERE id = $1", [arrived]);
    await pool.query("UPDATE orders SET status = 'ON_THE_WAY' WHERE id = $1", [onTheWay]);

    expect(names((await a()('GET', `/me/route?day=${DAY}`)).body)).toEqual(['đã tới', 'đang tới', 'đã liên hệ']);
    const confirmed = await a()('POST', '/me/route/confirm', { day: DAY, orderIds: [arrived, onTheWay, agreed] });
    expect(confirmed.status).toBe(200);
    expect(names((await admin()('GET', `/routes?courierId=${courierA}&day=${DAY}`)).body)).toEqual([
      'đã tới',
      'đang tới',
      'đã liên hệ',
    ]);
  });

  it('confirms an order and keeps it, refuses a stale set', async () => {
    const [first, second, third, waiting] = await insertOrders(adminId, [
      { name: 'một', date: DAY, time: '09:00' },
      { name: 'hai', date: DAY, time: '10:00' },
      { name: 'ba', date: DAY, time: '11:00' },
      { name: 'chờ', date: DAY, time: '12:00' },
    ]);
    await assign([first, second, third, waiting]);
    for (const [index, id] of [first, second, third].entries()) await agree(id, index);

    const stale = await a()('POST', '/me/route/confirm', { day: DAY, orderIds: [third, first] });
    expect(stale.status).toBe(409);
    expect(stale.body.code).toBe('ROUTE_STALE');
    const withWaiting = await a()('POST', '/me/route/confirm', { day: DAY, orderIds: [third, first, second, waiting] });
    expect(withWaiting.status).toBe(409);

    const confirmed = await a()('POST', '/me/route/confirm', { day: DAY, orderIds: [third, first, second] });
    expect(confirmed.status).toBe(200);
    expect(names(confirmed.body)).toEqual(['ba', 'một', 'hai']);
    expect(confirmed.body.status).toBe('CONFIRMED');
    expect(confirmed.body.confirmedAt).toEqual(expect.any(String));
    expect(names((await a()('GET', `/me/route?day=${DAY}`)).body)).toEqual(['ba', 'một', 'hai']);
  });

  it('appends orders agreed after confirming, and needs reconfirming with reasons', async () => {
    const [early, late, moved, extra] = await insertOrders(adminId, [
      { name: 'sớm', date: DAY, time: '09:00' },
      { name: 'muộn', date: DAY, time: '15:00' },
      { name: 'bị chuyển', date: DAY, time: '12:00' },
      { name: 'thêm', date: DAY, time: '08:00' },
    ]);
    await assign([early, late, moved, extra]);
    await agree(early, 1);
    await agree(late, 2);
    await agree(moved, 3);
    await a()('POST', '/me/route/confirm', { day: DAY, orderIds: [late, early, moved] });

    await agree(extra, 10);
    await assign([moved], courierB);
    await admin()('PATCH', `/orders/${early}`, { ceremonyTime: '09:30' });

    const route = (await a()('GET', `/me/route?day=${DAY}`)).body;
    expect(route.status).toBe('NEEDS_RECONFIRM');
    // Đơn đồng ý sau lúc chốt nối vào cuối, dù giờ cúng sớm hơn.
    expect(names(route)).toEqual(['muộn', 'sớm', 'thêm']);
    expect(route.reasons).toEqual(
      expect.arrayContaining([
        'Có 1 đơn mới',
        expect.stringMatching(/^DH\d{6} không còn trong tuyến$/),
        expect.stringMatching(/^DH\d{6} đổi giờ hoặc địa chỉ$/),
      ]),
    );

    const again = await a()('POST', '/me/route/confirm', { day: DAY, orderIds: [early, extra, late] });
    expect(again.body.status).toBe('CONFIRMED');
    expect(again.body.reasons).toEqual([]);
  });

  it('stays confirmed when only the company address changes', async () => {
    const [only] = await insertOrders(adminId, [{ name: 'một', date: DAY, time: '09:00' }]);
    await assign([only]);
    await agree(only, 1);
    await a()('POST', '/me/route/confirm', { day: DAY, orderIds: [only] });
    await admin()('PUT', '/settings', { name: 'Công ty Mẫu', address: '2 Lê Lợi, Quận 1', nearMinutes: 60 });
    const route = (await a()('GET', `/me/route?day=${DAY}`)).body;
    expect(route.status).toBe('CONFIRMED');
    expect(route.company.address).toBe('2 Lê Lợi, Quận 1');
  });

  it('shows only my orders and lets the manager read any courier route', async () => {
    const [mine, theirs] = await insertOrders(adminId, [
      { name: 'của A', date: DAY, time: '09:00' },
      { name: 'của B', date: DAY, time: '10:00' },
    ]);
    await assign([mine]);
    await assign([theirs], courierB);
    await agree(mine, 1);
    await agree(theirs, 2, b);

    expect(names((await a()('GET', `/me/route?day=${DAY}`)).body)).toEqual(['của A']);
    expect(names((await b()('GET', `/me/route?day=${DAY}`)).body)).toEqual(['của B']);
    expect((await a()('POST', '/me/route/confirm', { day: DAY, orderIds: [theirs] })).status).toBe(409);

    const managerView = await admin()('GET', `/routes?courierId=${courierB}&day=${DAY}`);
    expect(managerView.status).toBe(200);
    expect(names(managerView.body)).toEqual(['của B']);
    expect((await admin()('GET', `/routes?courierId=${adminId}&day=${DAY}`)).status).toBe(400);
  });

  it('rejects a bad day or body', async () => {
    expect((await a()('GET', '/me/route')).status).toBe(400);
    expect((await a()('GET', '/me/route?day=12/11/2026')).status).toBe(400);
    expect((await a()('POST', '/me/route/confirm', { day: DAY, orderIds: ['x'] })).status).toBe(400);
    expect((await a()('POST', '/me/route/confirm', { orderIds: [] })).status).toBe(400);
  });
});
