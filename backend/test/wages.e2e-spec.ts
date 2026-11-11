import { randomUUID } from 'node:crypto';
import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, loginToken } from './support/api';
import { completeBody, uploadReport } from './support/completion';
import { testPool } from './support/db';
import { insertOrders } from './support/orders';

const pool = testPool();
/** Ngày giao hôm nay theo giờ Việt Nam. */
const today = () => new Date(Date.now() + 7 * 3600_000).toISOString().slice(0, 10);
const tomorrow = () => new Date(Date.now() + 31 * 3600_000).toISOString().slice(0, 10);

interface WageRow {
  first_of_day: boolean;
  meters: number | null;
  order_fee_vnd: number;
  km_fee_vnd: number;
  total_vnd: number;
  missing_km: boolean;
  note: string;
}

describe('wages for completed orders (Phase 6 US2)', () => {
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
      await pool.query('DELETE FROM wage_rates WHERE created_by_id IS NOT NULL');
    } finally {
      await pool.end();
    }
  });
  beforeEach(async () => {
    await clearOrderTestData();
    await clearAuthTestData();
    await pool.query('DELETE FROM wage_rates WHERE created_by_id IS NOT NULL');
    adminId = await createAuthUser({ phone: '0900000681', role: 'ADMIN' });
    courierId = await createAuthUser({ phone: '0900000682', role: 'COURIER' });
    adminToken = await loginToken(server.url, '0900000681', 'ADMIN_WEB');
    courierToken = await loginToken(server.url, '0900000682', 'COURIER_APP');
  });

  /** Các đơn đã tới của ngày [day], đã chốt tuyến theo thứ tự truyền vào; [meters] là km GPS từng đơn. */
  async function arrivedRoute(meters: (number | null)[], day = today()): Promise<{ ids: string[]; runs: string[] }> {
    const ids = await insertOrders(adminId, meters.map((_, index) => ({ date: day, time: `0${8 + index}:00` })));
    await pool.query(
      "UPDATE orders SET status = 'CONTACTED', assignee_id = $2, assigned_at = now() WHERE id = ANY($1)",
      [ids, courierId],
    );
    const confirmed = await courier()('POST', '/me/route/confirm', { day, orderIds: ids });
    expect(confirmed.status).toBe(200);
    const runs: string[] = [];
    for (const [index, id] of ids.entries()) {
      const run = randomUUID();
      runs.push(run);
      await pool.query(
        `INSERT INTO runs (id, order_id, courier_id, started_at, arrived_at, gps_meters)
         VALUES ($1, $2, $3, now() - interval '1 hour', now(), $4)`,
        [run, id, courierId, meters[index]],
      );
    }
    await pool.query("UPDATE orders SET status = 'ARRIVED' WHERE id = ANY($1)", [ids]);
    return { ids, runs };
  }

  async function complete(id: string) {
    const photos = await uploadReport(courier(), id);
    const response = await courier()('POST', `/me/orders/${id}/complete`, completeBody(photos, { cashVnd: 1990000 }));
    expect(response.status).toBe(200);
    return response.body;
  }

  const wage = async (id: string) =>
    (await pool.query<WageRow>('SELECT * FROM order_wages WHERE order_id = $1', [id])).rows[0];

  it('first on the route gets the first-order fee even when it completes after another order', async () => {
    const { ids } = await arrivedRoute([12000, 18400]);
    const [a, b] = ids;
    await complete(b);
    expect(await wage(b)).toMatchObject({ first_of_day: true, order_fee_vnd: 120000, km_fee_vnd: 17000, total_vnd: 137000 });
    const done = await complete(a);
    expect(done.wage).toMatchObject({ firstOfDay: true, meters: 12000, orderFeeVnd: 120000, kmFeeVnd: 0, totalVnd: 120000 });
    expect(await wage(b)).toMatchObject({ first_of_day: false, order_fee_vnd: 100000, km_fee_vnd: 17000, total_vnd: 117000 });
    const changed = await pool.query("SELECT order_id FROM order_events WHERE type = 'WAGE_CHANGED'");
    expect(changed.rows.map((row) => row.order_id)).toEqual([b]);
  });

  it('marks missing km and charges no km fee', async () => {
    const { ids } = await arrivedRoute([null]);
    await complete(ids[0]);
    expect(await wage(ids[0])).toMatchObject({ meters: null, missing_km: true, km_fee_vnd: 0, total_vnd: 120000 });
  });

  it('uses the edited km, and recalculates when km is edited before the shift is closed', async () => {
    const { ids, runs } = await arrivedRoute([12000, 10000]);
    await pool.query('UPDATE runs SET edited_meters = 16000 WHERE id = $1', [runs[1]]);
    await complete(ids[0]);
    await complete(ids[1]);
    expect(await wage(ids[1])).toMatchObject({ meters: 16000, km_fee_vnd: 5000, total_vnd: 105000 });
    const edited = await admin()('PATCH', `/runs/${runs[1]}/km`, { editedMeters: 18400, reason: 'Theo sổ km' });
    expect(edited.status).toBe(200);
    expect(await wage(ids[1])).toMatchObject({ meters: 18400, km_fee_vnd: 17000, total_vnd: 117000, note: '' });
  });

  it('keeps the amounts of an order in a closed shift and leaves a note instead', async () => {
    const { ids, runs } = await arrivedRoute([12000]);
    await complete(ids[0]);
    const shift = randomUUID();
    await pool.query(
      `INSERT INTO shifts (id, courier_id, closed_at, order_count, cash_vnd, wage_vnd, due_vnd)
       VALUES ($1, $2, now(), 1, 1990000, 120000, 1870000)`,
      [shift, courierId],
    );
    await pool.query('UPDATE order_wages SET shift_id = $1 WHERE order_id = $2', [shift, ids[0]]);
    await admin()('PATCH', `/runs/${runs[0]}/km`, { editedMeters: 25000, reason: 'Theo sổ km' });
    const row = await wage(ids[0]);
    expect(row).toMatchObject({ meters: 12000, total_vnd: 120000 });
    expect(row.note).toContain('ca đã chốt');
  });

  it('applies a new rate only from its effective day; the later of two rates on the same day wins', async () => {
    await pool.query(
      `INSERT INTO wage_rates (first_order_vnd, next_order_vnd, free_meters, per_km_vnd, effective_from, created_by_id, created_at)
       VALUES (130000, 110000, 15000, 5000, $1, $2, now() - interval '1 minute'),
              (140000, 115000, 10000, 6000, $1, $2, now())`,
      [tomorrow(), adminId],
    );
    const { ids: todayIds } = await arrivedRoute([12000]);
    await complete(todayIds[0]);
    expect(await wage(todayIds[0])).toMatchObject({ order_fee_vnd: 120000, total_vnd: 120000 });
    const { ids: nextIds } = await arrivedRoute([12000], tomorrow());
    await complete(nextIds[0]);
    expect(await wage(nextIds[0])).toMatchObject({ order_fee_vnd: 140000, km_fee_vnd: 12000, total_vnd: 152000 });
    expect(await wage(todayIds[0])).toMatchObject({ total_vnd: 120000 });
  });

  it('shows the wage with the applied rate to the courier and the manager', async () => {
    const { ids } = await arrivedRoute([18400]);
    await complete(ids[0]);
    const mine = await courier()('GET', `/me/orders/${ids[0]}`);
    expect(mine.body.wage).toEqual({
      firstOfDay: true,
      meters: 18400,
      missingKm: false,
      orderFeeVnd: 120000,
      kmFeeVnd: 17000,
      totalVnd: 137000,
      shiftId: null,
    });
    const detail = await admin()('GET', `/orders/${ids[0]}`);
    expect(detail.body.wage).toMatchObject({
      totalVnd: 137000,
      note: '',
      rate: { firstOrderVnd: 120000, nextOrderVnd: 100000, freeMeters: 15000, perKmVnd: 5000, effectiveFrom: '2026-01-01' },
    });
  });
});
