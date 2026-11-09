import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, loginToken } from './support/api';
import { testPool } from './support/db';
import { insertOrders } from './support/orders';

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
    courierB = await createAuthUser({ phone: B_PHONE, role: 'COURIER' });
    adminToken = await loginToken(server.url, ADMIN_PHONE, 'ADMIN_WEB');
    aToken = await loginToken(server.url, A_PHONE, 'COURIER_APP');
    bToken = await loginToken(server.url, B_PHONE, 'COURIER_APP');
    await admin()('PUT', '/settings', { name: 'Công ty Mẫu', address: '1 Nguyễn Huệ, Quận 1', nearMinutes: 60 });
  });

  async function assign(ids: string[], to = courierA): Promise<void> {
    expect((await admin()('POST', '/orders/assign', { orderIds: ids, assigneeId: to })).status).toBe(200);
  }
  const names = (route: { stops: { customerName: string }[] }) => route.stops.map((stop) => stop.customerName);

  it('orders an unconfirmed route by time, same time by number, no time last', async () => {
    const ids = await insertOrders(adminId, [
      { name: 'không giờ', date: DAY, time: null },
      { name: 'chiều', date: DAY, time: '14:00' },
      { name: 'sáng 2', date: DAY, time: '09:00' },
      { name: 'sáng 1', date: DAY, time: '09:00' },
      { name: 'ngày khác', date: '2026-11-13', time: '08:00' },
    ]);
    await assign(ids);

    const response = await a()('GET', `/me/route?day=${DAY}`);

    expect(response.status).toBe(200);
    expect(names(response.body)).toEqual(['sáng 2', 'sáng 1', 'chiều', 'không giờ']);
    expect(response.body).toMatchObject({
      day: DAY,
      company: { name: 'Công ty Mẫu', address: '1 Nguyễn Huệ, Quận 1' },
      nearMinutes: 60,
      status: 'UNCONFIRMED',
      confirmedAt: null,
      reasons: [],
    });
    expect(response.body.stops[0]).not.toHaveProperty('priceVnd');
  });

  it('confirms an order and keeps it, refuses a stale set', async () => {
    const [first, second, third] = await insertOrders(adminId, [
      { name: 'một', date: DAY, time: '09:00' },
      { name: 'hai', date: DAY, time: '10:00' },
      { name: 'ba', date: DAY, time: '11:00' },
    ]);
    await assign([first, second, third]);

    const stale = await a()('POST', '/me/route/confirm', { day: DAY, orderIds: [third, first] });
    expect(stale.status).toBe(409);
    expect(stale.body.code).toBe('ROUTE_STALE');

    const confirmed = await a()('POST', '/me/route/confirm', { day: DAY, orderIds: [third, first, second] });
    expect(confirmed.status).toBe(200);
    expect(names(confirmed.body)).toEqual(['ba', 'một', 'hai']);
    expect(confirmed.body.status).toBe('CONFIRMED');
    expect(confirmed.body.confirmedAt).toEqual(expect.any(String));
    expect(names((await a()('GET', `/me/route?day=${DAY}`)).body)).toEqual(['ba', 'một', 'hai']);
  });

  it('needs reconfirming after new, removed or changed orders, with reasons', async () => {
    const [early, late, moved, extra] = await insertOrders(adminId, [
      { name: 'sớm', date: DAY, time: '09:00' },
      { name: 'muộn', date: DAY, time: '15:00' },
      { name: 'bị chuyển', date: DAY, time: '12:00' },
      { name: 'thêm', date: DAY, time: '10:30' },
    ]);
    await assign([early, late, moved]);
    await a()('POST', '/me/route/confirm', { day: DAY, orderIds: [late, early, moved] });

    await assign([extra]);
    await assign([moved], courierB);
    await admin()('PATCH', `/orders/${early}`, { ceremonyTime: '09:30' });

    const route = (await a()('GET', `/me/route?day=${DAY}`)).body;
    expect(route.status).toBe('NEEDS_RECONFIRM');
    // Đơn mới chen theo giờ: sau đơn cuối có giờ nhỏ hơn hoặc bằng 10:30 trong thứ tự đã chốt.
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
