import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, loginToken } from './support/api';
import { testPool } from './support/db';
import { insertOrders } from './support/orders';

const pool = testPool();
const ADMIN_PHONE = '0900000741';
const COURIER_PHONE = '0900000742';

/** Ngày và giờ hẹn (giờ Việt Nam) cách bây giờ [minutes] phút. */
function slot(minutes: number): { date: string; time: string } {
  const vn = new Date(Date.now() + minutes * 60_000 + 7 * 3600_000).toISOString();
  return { date: vn.slice(0, 10), time: vn.slice(11, 16) };
}

describe('late warnings for the manager', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let token = '';
  let adminId = '';
  let courierId = '';
  const call = () => apiCaller(server.url, () => token);

  beforeAll(async () => {
    server = await startServer();
  });
  afterAll(async () => {
    await server?.stop();
    try {
      await pool.query('UPDATE company_settings SET late_minutes = 30');
      await clearOrderTestData();
    } finally {
      await pool.end();
    }
  });
  beforeEach(async () => {
    await clearOrderTestData();
    await clearAuthTestData();
    await pool.query('UPDATE company_settings SET late_minutes = 30');
    adminId = await createAuthUser({ phone: ADMIN_PHONE, role: 'ADMIN' });
    courierId = await createAuthUser({ phone: COURIER_PHONE, role: 'COURIER' });
    token = await loginToken(server.url, ADMIN_PHONE, 'ADMIN_WEB');
  });

  /** Đơn đã chia, giờ hẹn cách bây giờ [minutes] phút. */
  async function held(name: string, minutes: number | null, status = 'CONTACTED'): Promise<string> {
    const target = slot(minutes ?? 0);
    const [id] = await insertOrders(adminId, [{ name, date: target.date, time: minutes === null ? null : target.time }]);
    if (status === 'NEW') return id;
    await pool.query('UPDATE orders SET status = $2, assignee_id = $3, assigned_at = now() WHERE id = $1', [
      id,
      status,
      courierId,
    ]);
    return id;
  }
  const byName = async (query = '') => {
    const items = (await call()('GET', `/orders${query}`)).body.items as {
      customerName: string;
      late: string | null;
      arrivedLateMinutes: number | null;
    }[];
    return Object.fromEntries(items.map((item) => [item.customerName, item]));
  };

  it('marks orders not arrived yet as soon late from the warning time, and late after the appointment', async () => {
    await held('còn xa', 90);
    await held('sắp trễ', 20);
    await held('đang tới sắp trễ', 25, 'ON_THE_WAY');
    await held('trễ', -5);
    await held('không giờ', null);
    await held('chưa chia', 10, 'NEW');

    const orders = await byName();
    expect(orders['còn xa'].late).toBeNull();
    expect(orders['sắp trễ'].late).toBe('SOON');
    expect(orders['đang tới sắp trễ'].late).toBe('SOON');
    expect(orders['trễ'].late).toBe('LATE');
    expect(orders['không giờ'].late).toBeNull();
    expect(orders['chưa chia'].late).toBeNull();

    const filtered = await byName('?late=1');
    expect(Object.keys(filtered).sort()).toEqual(['sắp trễ', 'trễ', 'đang tới sắp trễ'].sort());
  });

  it('uses the new warning time as soon as the manager changes it', async () => {
    await held('còn xa', 90);
    await call()('PUT', '/settings', { name: 'Công ty', address: '1 Nguyễn Huệ', nearMinutes: 60, lateMinutes: 120 });
    expect((await byName())['còn xa'].late).toBe('SOON');
  });

  it('counts how late an arrived order was and no longer warns about it', async () => {
    const late = await held('tới trễ', -30, 'ARRIVED');
    const onTime = await held('tới đúng giờ', -30, 'ARRIVED');
    const run = (id: string, minutesAfter: number) =>
      pool.query(
        `INSERT INTO runs (id, order_id, courier_id, started_at, arrived_at, gps_meters)
         SELECT gen_random_uuid(), o.id, $2, now() - interval '1 hour',
                ((o.ceremony_date + o.ceremony_time::time) AT TIME ZONE 'Asia/Ho_Chi_Minh') + make_interval(mins => $3), 1000
         FROM orders o WHERE o.id = $1`,
        [id, courierId, minutesAfter],
      );
    await run(late, 12);
    await run(onTime, -3);

    const orders = await byName();
    expect(orders['tới trễ']).toMatchObject({ late: null, arrivedLateMinutes: 12 });
    expect(orders['tới đúng giờ']).toMatchObject({ late: null, arrivedLateMinutes: null });
    expect(Object.keys(await byName('?late=1'))).toEqual([]);
  });

  it('filters by the new statuses and shows the late state on the courier route', async () => {
    const target = slot(-5);
    await held('trễ', -5);
    await held('đang tới', 200, 'ON_THE_WAY');
    expect(Object.keys(await byName('?status=ON_THE_WAY'))).toEqual(['đang tới']);
    expect(Object.keys(await byName('?status=ARRIVED'))).toEqual([]);

    const route = (await call()('GET', `/routes?courierId=${courierId}&day=${target.date}`)).body;
    const stop = route.stops.find((item: { customerName: string }) => item.customerName === 'trễ');
    expect(stop).toMatchObject({ late: 'LATE', arrivedLateMinutes: null, run: null });
    // App nhân viên đặt nhắc trên máy theo ngưỡng này.
    expect(route.lateMinutes).toBe(30);
  });
});
