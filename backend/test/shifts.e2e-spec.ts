import { randomUUID } from 'node:crypto';
import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, loginToken } from './support/api';
import { completeBody, uploadReport } from './support/completion';
import { testPool } from './support/db';
import { insertOrders } from './support/orders';

const pool = testPool();
const today = () => new Date(Date.now() + 7 * 3600_000).toISOString().slice(0, 10);
const tomorrow = () => new Date(Date.now() + 31 * 3600_000).toISOString().slice(0, 10);
const BANK = { bankBin: '970436', bankAccount: '0123456789', bankAccountName: 'CONG TY MAU' };

describe('closing a shift (Phase 6 US3)', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let adminToken = '';
  let courierToken = '';
  let adminId = '';
  let courierId = '';
  const admin = () => apiCaller(server.url, () => adminToken);
  const courier = () => apiCaller(server.url, () => courierToken);

  beforeAll(async () => {
    server = await startServer();
  });
  afterAll(async () => {
    await server?.stop();
    try {
      await clearOrderTestData();
      await pool.query("UPDATE company_settings SET bank_bin = '', bank_account = '', bank_account_name = ''");
    } finally {
      await pool.end();
    }
  });
  beforeEach(async () => {
    await clearOrderTestData();
    await clearAuthTestData();
    await pool.query('UPDATE company_settings SET bank_bin = $1, bank_account = $2, bank_account_name = $3', Object.values(BANK));
    adminId = await createAuthUser({ phone: '0900000691', role: 'ADMIN' });
    courierId = await createAuthUser({ phone: '0900000692', role: 'COURIER' });
    adminToken = await loginToken(server.url, '0900000691', 'ADMIN_WEB');
    courierToken = await loginToken(server.url, '0900000692', 'COURIER_APP');
  });

  /** Đơn đã tới của nhân viên (giá 1.000.000đ, cọc 0), chốt tuyến theo thứ tự; km GPS theo [meters]. */
  async function arrived(meters: number[], day = today()): Promise<string[]> {
    const ids = await insertOrders(adminId, meters.map((_, index) => ({ date: day, time: `0${8 + index}:00`, price: 1000000 })));
    await pool.query("UPDATE orders SET status = 'CONTACTED', assignee_id = $2, assigned_at = now() WHERE id = ANY($1)", [
      ids,
      courierId,
    ]);
    await courier()('POST', '/me/route/confirm', { day, orderIds: ids });
    for (const [index, id] of ids.entries()) {
      await pool.query(
        `INSERT INTO runs (id, order_id, courier_id, started_at, arrived_at, gps_meters) VALUES ($1, $2, $3, now(), now(), $4)`,
        [randomUUID(), id, courierId, meters[index]],
      );
    }
    await pool.query("UPDATE orders SET status = 'ARRIVED' WHERE id = ANY($1)", [ids]);
    return ids;
  }

  async function complete(id: string, payment: Record<string, unknown>) {
    const photos = await uploadReport(courier(), id);
    let extra = {};
    if (payment.method === 'TRANSFER') {
      const [shot] = await uploadReport(courier(), id, ['TRANSFER']);
      extra = { transferPhotoId: shot };
    }
    const response = await courier()('POST', `/me/orders/${id}/complete`, completeBody(photos, { ...payment, ...extra }));
    expect(response.status).toBe(200);
  }

  it('shows open orders and the three totals before closing', async () => {
    const [a, b] = await arrived([12000, 18400]);
    await complete(a, { method: 'CASH', cashVnd: 1000000 });
    const shift = await courier()('GET', '/me/shift');
    expect(shift.status).toBe(200);
    expect(shift.body).toMatchObject({ cashVnd: 1000000, wageVnd: 120000, dueVnd: 880000, openCount: 1 });
    expect(shift.body.orders).toEqual([
      { id: a, code: expect.stringMatching(/^DH/), customerName: expect.any(String), method: 'CASH', cashVnd: 1000000, wageVnd: 120000 },
    ]);
    const blocked = await courier()('POST', '/me/shifts', { id: randomUUID() });
    expect(blocked.status).toBe(409);
    expect(blocked.body.code).toBe('SHIFT_ORDERS_OPEN');
    expect(blocked.body.message).toContain('1 đơn');
    void b;
  });

  it('closes when nothing is left on the delivery tab; totals locked; sent twice makes one shift', async () => {
    const [a, b, c] = await arrived([12000, 18400, 5000]);
    await complete(a, { method: 'CASH', cashVnd: 1000000 });
    await complete(b, { method: 'TRANSFER', cashVnd: 0 });
    await complete(c, { method: 'CASH', cashVnd: 800000, note: 'Khách trả thiếu' });
    // Đơn ngày mai chưa giao không chặn chốt ca.
    const [later] = await insertOrders(adminId, [{ date: tomorrow() }]);
    await pool.query("UPDATE orders SET status = 'CONTACTED', assignee_id = $2 WHERE id = $1", [later, courierId]);
    const id = randomUUID();
    const closed = await courier()('POST', '/me/shifts', { id });
    expect(closed.status).toBe(201);
    expect(closed.body).toMatchObject({
      id,
      orderCount: 3,
      cashVnd: 1800000,
      wageVnd: 120000 + 117000 + 100000,
      dueVnd: 1800000 - 337000,
      reconciled: false,
    });
    const again = await courier()('POST', '/me/shifts', { id });
    expect(again.status).toBe(200);
    expect((await pool.query('SELECT count(*)::int AS n FROM shifts')).rows[0].n).toBe(1);
    const locked = await pool.query('SELECT count(*)::int AS n FROM order_wages WHERE shift_id = $1', [id]);
    expect(locked.rows[0].n).toBe(3);
    expect((await courier()('GET', '/me/shift')).body).toMatchObject({ orders: [], cashVnd: 0, wageVnd: 0, dueVnd: 0 });
  });

  it('refuses an empty shift, and allows a negative amount due when cash is less than the wage', async () => {
    expect((await courier()('POST', '/me/shifts', { id: randomUUID() })).body.code).toBe('SHIFT_EMPTY');
    const [a] = await arrived([12000]);
    await complete(a, { method: 'TRANSFER', cashVnd: 0 });
    const closed = await courier()('POST', '/me/shifts', { id: randomUUID() });
    expect(closed.body).toMatchObject({ cashVnd: 0, wageVnd: 120000, dueVnd: -120000 });
  });

  it('closes a second shift the same day for orders added after the first one', async () => {
    const [a] = await arrived([12000]);
    await complete(a, { method: 'CASH', cashVnd: 1000000 });
    expect((await courier()('POST', '/me/shifts', { id: randomUUID() })).status).toBe(201);
    const [d] = await arrived([3000]);
    await complete(d, { method: 'CASH', cashVnd: 1000000 });
    const second = await courier()('POST', '/me/shifts', { id: randomUUID() });
    expect(second.body).toMatchObject({ orderCount: 1, wageVnd: 100000 });
    const history = await courier()('GET', '/me/shifts');
    expect(history.body.items).toHaveLength(2);
    expect(history.body.items[0]).toMatchObject({ orderCount: 1, reconciled: false });
  });

  it('is for couriers only', async () => {
    expect((await admin()('GET', '/me/shift')).status).toBe(403);
    expect((await admin()('POST', '/me/shifts', { id: randomUUID() })).status).toBe(403);
    expect((await courier()('POST', '/me/shifts', { id: 'x' })).status).toBe(400);
  });
});
