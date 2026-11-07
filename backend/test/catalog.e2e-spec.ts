import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, loginToken } from './support/api';

describe('catalog: packages and templates', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let token = '';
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
    await createAuthUser({ phone: '0900000701', role: 'ADMIN' });
    token = await loginToken(server.url, '0900000701', 'ADMIN_WEB');
  });

  it('creates, lists in order, renames, reprices and retires a package', async () => {
    const first = await call('POST', '/packages', { name: 'Gói Thử', priceVnd: 999000 });
    expect(first.status).toBe(201);
    expect(first.body).toMatchObject({ name: 'Gói Thử', priceVnd: 999000, isActive: true });
    await call('POST', '/packages', { name: 'Gói Hai', priceVnd: 1990000 });

    const updated = await call('PATCH', `/packages/${first.body.id}`, {
      name: 'Gói Một',
      priceVnd: 1000000,
      isActive: false,
    });
    expect(updated.status).toBe(200);
    expect(updated.body).toMatchObject({ name: 'Gói Một', priceVnd: 1000000, isActive: false });

    const list = await call('GET', '/packages');
    expect(list.body.map((item: { name: string }) => item.name)).toEqual(['Gói Một', 'Gói Hai']);
  });

  it('rejects a duplicate name, a negative or fractional price and an empty name', async () => {
    await call('POST', '/packages', { name: 'Gói Thử', priceVnd: 999000 });
    expect((await call('POST', '/packages', { name: 'gói thử ', priceVnd: 1 })).status).toBe(409);
    expect((await call('POST', '/packages', { name: 'Gói Âm', priceVnd: -1 })).status).toBe(400);
    expect((await call('POST', '/packages', { name: 'Gói Lẻ', priceVnd: 10.5 })).status).toBe(400);
    expect((await call('POST', '/packages', { name: '  ', priceVnd: 1 })).status).toBe(400);
    expect((await call('PATCH', '/packages/00000000-0000-0000-0000-000000000000', { priceVnd: 1 })).status).toBe(404);
  });

  it('creates a template with items and replaces items on update', async () => {
    const created = await call('POST', '/templates', {
      name: 'Mẫu Thử',
      items: [
        { name: 'Xôi gấc', unit: 'dĩa', quantity: 1 },
        { name: 'Chè', unit: 'chén', quantity: 12, note: 'ít ngọt' },
      ],
    });
    expect(created.status).toBe(201);
    expect(created.body.items).toEqual([
      { name: 'Xôi gấc', unit: 'dĩa', quantity: 1, note: '' },
      { name: 'Chè', unit: 'chén', quantity: 12, note: 'ít ngọt' },
    ]);

    const updated = await call('PATCH', `/templates/${created.body.id}`, {
      items: [{ name: 'Gà luộc', unit: 'con', quantity: 1 }],
    });
    expect(updated.status).toBe(200);
    expect(updated.body).toMatchObject({ name: 'Mẫu Thử', items: [{ name: 'Gà luộc', unit: 'con', quantity: 1, note: '' }] });

    const list = await call('GET', '/templates');
    expect(list.body).toHaveLength(1);
  });

  it('rejects an item with quantity below one and a duplicate template name', async () => {
    const bad = await call('POST', '/templates', { name: 'Mẫu Sai', items: [{ name: 'Xôi', unit: 'dĩa', quantity: 0 }] });
    expect(bad.status).toBe(400);
    await call('POST', '/templates', { name: 'Mẫu Thử', items: [] });
    expect((await call('POST', '/templates', { name: 'MẪU THỬ', items: [] })).status).toBe(409);
  });
});
