import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, loginToken } from './support/api';
import { testPool } from './support/db';

const pool = testPool();
const vnDay = (offsetDays: number) => new Date(Date.now() + 7 * 3600_000 + offsetDays * 86_400_000).toISOString().slice(0, 10);
const RATE = { firstOrderVnd: 120000, nextOrderVnd: 110000, freeMeters: 15000, perKmVnd: 5000 };

describe('wage rates in settings (Phase 6 US5)', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let adminToken = '';
  let courierToken = '';
  let adminId = '';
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
    adminId = await createAuthUser({ phone: '0900000711', role: 'ADMIN' });
    await createAuthUser({ phone: '0900000712', role: 'COURIER' });
    adminToken = await loginToken(server.url, '0900000711', 'ADMIN_WEB');
    courierToken = await loginToken(server.url, '0900000712', 'COURIER_APP');
  });

  it('shows the default rate as current with an empty author', async () => {
    const rates = await admin()('GET', '/wage-rates');
    expect(rates.status).toBe(200);
    expect(rates.body.current).toMatchObject({
      firstOrderVnd: 120000,
      nextOrderVnd: 100000,
      freeMeters: 15000,
      perKmVnd: 5000,
      effectiveFrom: '2026-01-01',
      createdBy: null,
    });
    expect(rates.body.history).toHaveLength(1);
  });

  it('adds a rate from tomorrow: today keeps the current one, history lists both, newest first', async () => {
    const created = await admin()('POST', '/wage-rates', { ...RATE, effectiveFrom: vnDay(1) });
    expect(created.status).toBe(201);
    expect(created.body).toMatchObject({ ...RATE, effectiveFrom: vnDay(1), createdBy: { id: adminId } });
    const rates = await admin()('GET', '/wage-rates');
    expect(rates.body.current).toMatchObject({ nextOrderVnd: 100000 });
    expect(rates.body.history.map((rate: { nextOrderVnd: number }) => rate.nextOrderVnd)).toEqual([110000, 100000]);
  });

  it('a rate from today applies at once; the later of two rates on the same day wins', async () => {
    await admin()('POST', '/wage-rates', { ...RATE, effectiveFrom: vnDay(0) });
    await admin()('POST', '/wage-rates', { ...RATE, nextOrderVnd: 115000, effectiveFrom: vnDay(0) });
    const rates = await admin()('GET', '/wage-rates');
    expect(rates.body.current).toMatchObject({ nextOrderVnd: 115000, effectiveFrom: vnDay(0) });
    expect(rates.body.history).toHaveLength(3);
  });

  it('refuses a past day, negative or fractional money, and free km with more than one decimal', async () => {
    const bad = [
      { ...RATE, effectiveFrom: vnDay(-1) },
      { ...RATE, effectiveFrom: '2026-02-30' },
      { ...RATE, effectiveFrom: vnDay(1), firstOrderVnd: -1 },
      { ...RATE, effectiveFrom: vnDay(1), perKmVnd: 5000.5 },
      { ...RATE, effectiveFrom: vnDay(1), freeMeters: 15050 },
      { ...RATE, effectiveFrom: vnDay(1), nextOrderVnd: undefined },
    ];
    for (const body of bad) {
      const response = await admin()('POST', '/wage-rates', body);
      expect({ body, status: response.status }).toEqual({ body, status: 400 });
    }
    expect((await pool.query('SELECT count(*)::int AS n FROM wage_rates WHERE created_by_id IS NOT NULL')).rows[0].n).toBe(0);
  });

  it('is for managers only', async () => {
    expect((await courier()('GET', '/wage-rates')).status).toBe(403);
    expect((await courier()('POST', '/wage-rates', { ...RATE, effectiveFrom: vnDay(1) })).status).toBe(403);
  });
});
