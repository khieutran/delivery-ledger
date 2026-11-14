import { randomUUID } from 'node:crypto';
import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, loginToken } from './support/api';
import { completeBody, uploadReport } from './support/completion';
import { testPool } from './support/db';
import { insertOrders } from './support/orders';

const pool = testPool();
/** Ngày theo giờ Việt Nam, lệch [days] ngày so với hôm nay. */
const vnDay = (days = 0) => new Date(Date.now() + 7 * 3600_000 + days * 86_400_000).toISOString().slice(0, 10);
const thisMonth = () => vnDay().slice(0, 7);
/** Tháng trước (luôn đã qua), để test không phụ thuộc hôm nay là ngày mấy. */
function lastMonth(): string {
  const [y, m] = thisMonth().split('-').map(Number);
  return m === 1 ? `${y - 1}-12` : `${y}-${String(m - 1).padStart(2, '0')}`;
}

describe('courier income by day and month (Phase 012)', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let adminId = '';
  let courierId = '';
  let otherId = '';
  const tokens: Record<'admin' | 'me' | 'other', string> = { admin: '', me: '', other: '' };
  const call = (who: keyof typeof tokens) => apiCaller(server.url, () => tokens[who]);

  beforeAll(async () => {
    server = await startServer();
  });
  afterAll(async () => {
    await server?.stop();
    try {
      await clearOrderTestData();
    } finally {
      await pool.end();
    }
  });
  beforeEach(async () => {
    await clearOrderTestData();
    await clearAuthTestData();
    adminId = await createAuthUser({ phone: '0900000721', role: 'ADMIN' });
    courierId = await createAuthUser({ phone: '0900000722', role: 'COURIER' });
    otherId = await createAuthUser({ phone: '0900000723', role: 'COURIER' });
    tokens.admin = await loginToken(server.url, '0900000721', 'ADMIN_WEB');
    tokens.me = await loginToken(server.url, '0900000722', 'COURIER_APP');
    tokens.other = await loginToken(server.url, '0900000723', 'COURIER_APP');
  });

  /** Đơn đã tới ngày [day] của [who] (giá 1.000.000đ, cọc 0), chốt tuyến theo thứ tự; km GPS theo [meters]. */
  async function arrived(day: string, meters: number[], who: 'me' | 'other' = 'me'): Promise<string[]> {
    const owner = who === 'me' ? courierId : otherId;
    const ids = await insertOrders(adminId, meters.map((_, i) => ({ date: day, time: `0${8 + i}:00`, price: 1000000 })));
    await pool.query("UPDATE orders SET status = 'CONTACTED', assignee_id = $2, assigned_at = now() WHERE id = ANY($1)", [
      ids,
      owner,
    ]);
    await call(who)('POST', '/me/route/confirm', { day, orderIds: ids });
    for (const [i, id] of ids.entries()) {
      await pool.query(
        'INSERT INTO runs (id, order_id, courier_id, started_at, arrived_at, gps_meters) VALUES ($1, $2, $3, now(), now(), $4)',
        [randomUUID(), id, owner, meters[i]],
      );
    }
    await pool.query("UPDATE orders SET status = 'ARRIVED' WHERE id = ANY($1)", [ids]);
    return ids;
  }

  async function complete(ids: string[], who: 'me' | 'other' = 'me') {
    for (const id of ids) {
      const photos = await uploadReport(call(who), id);
      const done = await call(who)('POST', `/me/orders/${id}/complete`, completeBody(photos, { cashVnd: 1000000 }));
      expect(done.status).toBe(200);
    }
  }

  async function closeShift(who: 'me' | 'other' = 'me'): Promise<string> {
    const id = randomUUID();
    expect((await call(who)('POST', '/me/shifts', { id })).status).toBe(201);
    return id;
  }

  describe('GET /me/income/day', () => {
    it('lists the day orders by delivery day with wage split, closed flag, total and pending', async () => {
      const day = `${lastMonth()}-10`;
      const [a, b] = await arrived(day, [12000, 18400]);
      await complete([b, a]);
      const res = await call('me')('GET', `/me/income/day?day=${day}`);
      expect(res.status).toBe(200);
      expect(res.body).toMatchObject({ day, wageVnd: 237000, pending: true, shifts: [] });
      expect(res.body.orders.map((o: { id: string }) => o.id)).toEqual([b, a]);
      expect(res.body.orders[1]).toMatchObject({
        id: a,
        code: expect.stringMatching(/^DH/),
        customerName: expect.any(String),
        completedAt: expect.any(String),
        firstOfDay: true,
        orderFeeVnd: 120000,
        kmFeeVnd: 0,
        meters: 12000,
        wageVnd: 120000,
        closed: false,
      });
      expect(res.body.orders[0]).toMatchObject({ firstOfDay: false, orderFeeVnd: 100000, kmFeeVnd: 17000, wageVnd: 117000 });

      const shiftId = await closeShift();
      const after = await call('me')('GET', `/me/income/day?day=${day}`);
      expect(after.body).toMatchObject({ pending: false, wageVnd: 237000 });
      expect(after.body.orders.every((o: { closed: boolean }) => o.closed)).toBe(true);
      // Ca thuộc ngày theo giờ chốt (hôm nay), không theo ngày giao của đơn.
      expect(after.body.shifts).toEqual([]);
      const today = await call('me')('GET', `/me/income/day?day=${vnDay()}`);
      expect(today.body.shifts).toEqual([
        { id: shiftId, closedAt: expect.any(String), orderCount: 2, wageVnd: 237000, reconciled: false },
      ]);
      expect(today.body.orders).toEqual([]);
    });

    it('puts a shift closed after midnight Vietnam time on the day it was closed', async () => {
      const day = `${lastMonth()}-10`;
      await complete(await arrived(day, [5000]));
      const shiftId = await closeShift();
      // 00:30 ngày 11 giờ VN = 17:30 UTC ngày 10.
      await pool.query("UPDATE shifts SET closed_at = $2::timestamptz WHERE id = $1", [shiftId, `${day}T17:30:00Z`]);
      expect((await call('me')('GET', `/me/income/day?day=${day}`)).body.shifts).toEqual([]);
      const next = await call('me')('GET', `/me/income/day?day=${lastMonth()}-11`);
      expect(next.body.shifts.map((s: { id: string }) => s.id)).toEqual([shiftId]);
      expect(next.body.orders).toEqual([]);
    });

    it('shows only my own income and checks the day', async () => {
      const day = `${lastMonth()}-10`;
      await complete(await arrived(day, [5000], 'other'), 'other');
      expect((await call('me')('GET', `/me/income/day?day=${day}`)).body).toMatchObject({ orders: [], wageVnd: 0, pending: false });
      expect((await call('me')('GET', '/me/income/day?day=2026-13-01')).status).toBe(400);
      expect((await call('me')('GET', '/me/income/day')).status).toBe(400);
      expect((await call('me')('GET', `/me/income/day?day=${vnDay(1)}`)).status).toBe(400);
      expect((await call('admin')('GET', `/me/income/day?day=${day}`)).status).toBe(403);
    });
  });

  describe('GET /me/income/month', () => {
    it('counts only orders in closed shifts; pending orders apart; days CLOSED or PENDING', async () => {
      const m = lastMonth();
      const day10 = await arrived(`${m}-10`, [12000, 18400]);
      await complete(day10);
      const shiftA = await closeShift();
      const day12 = await arrived(`${m}-12`, [20000]);
      await complete(day12);
      const shiftB = await closeShift();
      await pool.query("UPDATE shifts SET closed_at = $2::timestamptz WHERE id = $1", [shiftA, `${m}-10T12:00:00Z`]);
      await pool.query("UPDATE shifts SET closed_at = $2::timestamptz WHERE id = $1", [shiftB, `${m}-12T12:00:00Z`]);
      // Ngày 12 có thêm một đơn hoàn thành chưa chốt ca.
      const late = await arrived(`${m}-12`, [3000]);
      await complete(late);
      // Ngày 15 chỉ có đơn chưa chốt ca.
      await complete(await arrived(`${m}-15`, [4000]));

      const res = await call('me')('GET', `/me/income/month?month=${m}`);
      expect(res.status).toBe(200);
      expect(res.body).toMatchObject({
        month: m,
        // ngày 10: 120.000 + 117.000; ngày 12: 120.000 + 25.000 (20 km)
        wageVnd: 382000,
        orderFeeVnd: 340000,
        kmFeeVnd: 42000,
        orderCount: 3,
        dayCount: 2,
        pending: { orderCount: 2, wageVnd: 220000 },
      });
      expect(res.body.days).toEqual([
        { day: `${m}-10`, status: 'CLOSED' },
        { day: `${m}-12`, status: 'CLOSED' },
        { day: `${m}-15`, status: 'PENDING' },
      ]);
      expect(res.body.shifts.map((s: { id: string }) => s.id)).toEqual([shiftB, shiftA]);
      expect(res.body.shifts[1]).toMatchObject({ orderCount: 2, wageVnd: 237000, reconciled: false, closedAt: expect.any(String) });
    });

    it('moves a day from PENDING to CLOSED and adds it to the totals once the shift is closed', async () => {
      const m = lastMonth();
      await complete(await arrived(`${m}-20`, [5000]));
      const before = await call('me')('GET', `/me/income/month?month=${m}`);
      expect(before.body).toMatchObject({ wageVnd: 0, orderCount: 0, dayCount: 0, pending: { orderCount: 1, wageVnd: 120000 } });
      expect(before.body.days).toEqual([{ day: `${m}-20`, status: 'PENDING' }]);
      await closeShift();
      const after = await call('me')('GET', `/me/income/month?month=${m}`);
      expect(after.body).toMatchObject({ wageVnd: 120000, orderCount: 1, dayCount: 1, pending: { orderCount: 0, wageVnd: 0 } });
      expect(after.body.days).toEqual([{ day: `${m}-20`, status: 'CLOSED' }]);
    });

    it('returns zeros for an empty month and checks the month', async () => {
      const res = await call('me')('GET', `/me/income/month?month=${thisMonth()}`);
      expect(res.body).toEqual({
        month: thisMonth(),
        wageVnd: 0,
        orderFeeVnd: 0,
        kmFeeVnd: 0,
        orderCount: 0,
        dayCount: 0,
        pending: { orderCount: 0, wageVnd: 0 },
        days: [],
        shifts: [],
      });
      const [y, mo] = thisMonth().split('-').map(Number);
      const next = mo === 12 ? `${y + 1}-01` : `${y}-${String(mo + 1).padStart(2, '0')}`;
      expect((await call('me')('GET', `/me/income/month?month=${next}`)).status).toBe(400);
      expect((await call('me')('GET', '/me/income/month?month=2026-1')).status).toBe(400);
      expect((await call('me')('GET', '/me/income/month')).status).toBe(400);
      expect((await call('admin')('GET', `/me/income/month?month=${thisMonth()}`)).status).toBe(403);
    });
  });
});
