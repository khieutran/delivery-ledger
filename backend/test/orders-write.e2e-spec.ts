import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, loginToken } from './support/api';

describe('create, edit and cancel orders', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let token = '';
  let call: ReturnType<typeof apiCaller>;

  const input = (overrides: Record<string, unknown> = {}) => ({
    customerName: 'chị Mai',
    phones: ['0900000401'],
    district: 'Gò Vấp',
    address: '45 Đường Mẫu',
    ceremonyDate: '2026-11-12',
    ceremonyTime: '14:00',
    packageName: 'Gói 2',
    priceVnd: 1990000,
    templateName: 'Nhà mới',
    depositVnd: 300000,
    gifts: '2 tháp sen',
    note: 'Gọi trước',
    source: 'MESSAGE',
    items: [{ name: 'Gà luộc', unit: 'con', quantity: 1 }],
    ...overrides,
  });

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
    await createAuthUser({ phone: '0900000731', role: 'ADMIN' });
    token = await loginToken(server.url, '0900000731', 'ADMIN_WEB');
  });

  it('creates an order with items and returns it with a code', async () => {
    const { status, body } = await call('POST', '/orders', input());
    expect(status).toBe(201);
    expect(body).toMatchObject({
      customerName: 'chị Mai',
      ceremonyTime: '14:00',
      gifts: '2 tháp sen',
      source: 'MESSAGE',
      status: 'NEW',
      items: [{ name: 'Gà luộc', unit: 'con', quantity: 1, note: '' }],
    });
    expect(body.code).toMatch(/^DH\d{6}$/);
  });

  it('edits fields and replaces items of an open order', async () => {
    const created = await call('POST', '/orders', input());
    const { status, body } = await call('PATCH', `/orders/${created.body.id}`, {
      address: '99 Đường Mới',
      ceremonyTime: null,
      items: [{ name: 'Xôi', unit: 'dĩa', quantity: 2 }],
    });
    expect(status).toBe(200);
    expect(body).toMatchObject({ address: '99 Đường Mới', ceremonyTime: null, customerName: 'chị Mai' });
    expect(body.items).toEqual([{ name: 'Xôi', unit: 'dĩa', quantity: 2, note: '', change: null }]);
  });

  it('rejects an edit that makes the deposit larger than the price', async () => {
    const created = await call('POST', '/orders', input());
    expect((await call('PATCH', `/orders/${created.body.id}`, { priceVnd: 100000 })).status).toBe(400);
  });

  it('cancels an order, keeps it readable and locks it against edits', async () => {
    const created = await call('POST', '/orders', input());
    const cancelled = await call('POST', `/orders/${created.body.id}/cancel`);
    expect(cancelled.status).toBe(200);
    expect(cancelled.body.status).toBe('CANCELLED');
    expect((await call('GET', `/orders/${created.body.id}`)).body.status).toBe('CANCELLED');
    const locked = await call('PATCH', `/orders/${created.body.id}`, { address: 'x' });
    expect(locked.status).toBe(409);
    expect(locked.body.code).toBe('ORDER_LOCKED');
    expect((await call('POST', `/orders/${created.body.id}/cancel`)).status).toBe(409);
  });

  it('keeps the order price when the package price changes later', async () => {
    const pkg = await call('POST', '/packages', { name: 'Gói Giá Cũ', priceVnd: 1000000 });
    const created = await call('POST', '/orders', input({ packageId: pkg.body.id, packageName: 'Gói Giá Cũ', priceVnd: 1000000, depositVnd: 0 }));
    await call('PATCH', `/packages/${pkg.body.id}`, { priceVnd: 2000000 });
    expect((await call('GET', `/orders/${created.body.id}`)).body.priceVnd).toBe(1000000);
  });

  it('rejects an unknown package id and an unknown order', async () => {
    const unknown = '00000000-0000-0000-0000-000000000000';
    expect((await call('POST', '/orders', input({ packageId: unknown }))).status).toBe(400);
    expect((await call('PATCH', `/orders/${unknown}`, { address: 'x' })).status).toBe(404);
    expect((await call('POST', `/orders/${unknown}/cancel`)).status).toBe(404);
  });
});
