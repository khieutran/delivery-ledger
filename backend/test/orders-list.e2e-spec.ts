import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, fastestMs, loginToken } from './support/api';
import { insertManyOrders, insertOrders } from './support/orders';

describe('GET /orders', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let token = '';
  let adminId = '';
  let call: ReturnType<typeof apiCaller>;

  beforeAll(async () => {
    server = await startServer();
    call = apiCaller(server.url, () => token);
  });
  afterAll(async () => {
    await clearOrderTestData();
    await server?.stop();
  });
  beforeEach(async () => {
    await clearOrderTestData();
    await clearAuthTestData();
    adminId = await createAuthUser({ phone: '0900000711', role: 'ADMIN' });
    token = await loginToken(server.url, '0900000711', 'ADMIN_WEB');
  });

  const names = (body: { items: Array<{ customerName: string }> }) => body.items.map((item) => item.customerName);

  it('sorts by date then time by default and exposes order fields with a code', async () => {
    await insertOrders(adminId, [
      { name: 'B', date: '2026-11-09', time: '08:00' },
      { name: 'A', date: '2026-11-08', time: '14:00' },
      { name: 'C', date: '2026-11-08', time: '07:30' },
      { name: 'D', date: '2026-11-08', time: null },
    ]);
    const { status, body } = await call('GET', '/orders');
    expect(status).toBe(200);
    expect(names(body)).toEqual(['C', 'A', 'D', 'B']);
    expect(body.total).toBe(4);
    expect(body.items[0]).toMatchObject({
      customerName: 'C',
      district: 'Quận 1',
      ceremonyDate: '2026-11-08',
      ceremonyTime: '07:30',
      packageName: 'Gói 2',
      priceVnd: 1990000,
      depositVnd: 0,
      status: 'NEW',
      source: 'EXCEL',
    });
    expect(body.items[0].code).toMatch(/^DH\d{6}$/);
  });

  it('filters by several districts and counts orders per district', async () => {
    await insertOrders(adminId, [
      { name: 'A', district: 'Quận 1' },
      { name: 'B', district: 'Thủ Đức' },
      { name: 'C', district: 'Thủ Đức' },
      { name: 'D', district: 'Gò Vấp' },
    ]);
    const { body } = await call('GET', `/orders?district=${encodeURIComponent('Thủ Đức')}&district=${encodeURIComponent('Gò Vấp')}`);
    expect(names(body).sort()).toEqual(['B', 'C', 'D']);
    expect(body.districtCounts).toEqual({ 'Quận 1': 1, 'Thủ Đức': 2, 'Gò Vấp': 1 });
  });

  it('filters by date range and status, and searches by name, phone or code', async () => {
    const [first] = await insertOrders(adminId, [
      { name: 'chị Lan', phone: '0900000101', date: '2026-11-08' },
      { name: 'anh Minh', phone: '0900000102', date: '2026-11-10' },
      { name: 'chị Hồng', phone: '0900000103', date: '2026-11-12', status: 'CANCELLED' },
    ]);
    expect(names((await call('GET', '/orders?from=2026-11-09&to=2026-11-12')).body)).toEqual(['anh Minh', 'chị Hồng']);
    expect(names((await call('GET', '/orders?status=CANCELLED')).body)).toEqual(['chị Hồng']);
    expect(names((await call('GET', `/orders?q=${encodeURIComponent('lan')}`)).body)).toEqual(['chị Lan']);
    expect(names((await call('GET', '/orders?q=0900000102')).body)).toEqual(['anh Minh']);
    const detail = await call('GET', `/orders/${first}`);
    expect(names((await call('GET', `/orders?q=${detail.body.code}`)).body)).toEqual(['chị Lan']);
  });

  it('sorts by district or price in both directions', async () => {
    await insertOrders(adminId, [
      { name: 'A', district: 'Thủ Đức', price: 999000 },
      { name: 'B', district: 'Bình Thạnh', price: 3290000 },
      { name: 'C', district: 'Quận 1', price: 1990000 },
    ]);
    expect(names((await call('GET', '/orders?sort=price&order=desc')).body)).toEqual(['B', 'C', 'A']);
    expect(names((await call('GET', '/orders?sort=district')).body)).toEqual(['B', 'C', 'A']);
  });

  it('returns one order with its items and 404 for an unknown id', async () => {
    const [id] = await insertOrders(adminId, [{ name: 'A' }]);
    const found = await call('GET', `/orders/${id}`);
    expect(found.status).toBe(200);
    expect(found.body).toMatchObject({ id, customerName: 'A', items: [] });
    expect((await call('GET', '/orders/00000000-0000-0000-0000-000000000000')).status).toBe(404);
    expect((await call('GET', '/orders/khong-phai-id')).status).toBe(404);
  });

  it('rejects invalid filters', async () => {
    expect((await call('GET', '/orders?from=08-11-2026')).status).toBe(400);
    expect((await call('GET', '/orders?status=DONE')).status).toBe(400);
    expect((await call('GET', '/orders?sort=name')).status).toBe(400);
    expect((await call('GET', `/orders?district=${encodeURIComponent('Hà Nội')}`)).status).toBe(400);
  });

  it('answers 500 orders filtered by district and date in under one second', async () => {
    await insertManyOrders(adminId, 500);
    let status = 0;
    let body: { items: { district: string }[] } = { items: [] };
    // Lấy lần nhanh nhất trong 3 lần để máy bận không làm đỏ test.
    const ms = await fastestMs(3, async () => {
      ({ status, body } = await call('GET', `/orders?district=${encodeURIComponent('Thủ Đức')}&from=2026-11-05&to=2026-11-05`));
    });
    expect(status).toBe(200);
    expect(ms).toBeLessThan(1000);
    expect(body.items.every((item: { district: string }) => item.district === 'Thủ Đức')).toBe(true);
  });
});
