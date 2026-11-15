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

  it('creates a package with standard items and replaces them on update (specs/013 FR-001)', async () => {
    const created = await call('POST', '/packages', {
      name: 'Gói Chuẩn',
      priceVnd: 1000000,
      items: [
        { name: 'Trái cây', unit: 'mâm', quantity: 1, note: '5 loại theo mùa' },
        { name: 'Hoa cúng', unit: 'bình', quantity: 1 },
      ],
    });
    expect(created.status).toBe(201);
    expect(created.body.items).toEqual([
      { name: 'Trái cây', unit: 'mâm', quantity: 1, note: '5 loại theo mùa' },
      { name: 'Hoa cúng', unit: 'bình', quantity: 1, note: '' },
    ]);

    const updated = await call('PATCH', `/packages/${created.body.id}`, {
      items: [
        { name: 'Nhang đèn', unit: 'bộ', quantity: 1 },
        { name: 'Trái cây', unit: 'mâm', quantity: 2 },
      ],
    });
    expect(updated.status).toBe(200);
    expect(updated.body.items.map((item: { name: string }) => item.name)).toEqual(['Nhang đèn', 'Trái cây']);

    const list = await call('GET', '/packages');
    expect(list.body[0].items).toHaveLength(2);
    expect((await call('POST', '/packages', { name: 'Gói Rỗng', priceVnd: 1 })).body.items).toEqual([]);
  });

  it('rejects bad standard items: 41 items, quantity 0 or 1000, empty name', async () => {
    const many = Array.from({ length: 41 }, (_, i) => ({ name: `Món ${i}`, unit: 'cái', quantity: 1 }));
    expect((await call('POST', '/packages', { name: 'Gói Nhiều', priceVnd: 1, items: many })).status).toBe(400);
    for (const bad of [
      { name: 'Xôi', unit: 'dĩa', quantity: 0 },
      { name: 'Xôi', unit: 'dĩa', quantity: 1000 },
      { name: '  ', unit: 'dĩa', quantity: 1 },
    ]) {
      expect((await call('POST', '/packages', { name: 'Gói Sai', priceVnd: 1, items: [bad] })).status).toBe(400);
    }
  });

  it('templates no longer take items (ITEMS_MOVED) and do not return them', async () => {
    const created = await call('POST', '/templates', { name: 'Mẫu Thử' });
    expect(created.status).toBe(201);
    expect(created.body).not.toHaveProperty('items');

    const withItems = await call('POST', '/templates', { name: 'Mẫu Có Hàng', items: [] });
    expect(withItems.status).toBe(400);
    expect(withItems.body.code).toBe('ITEMS_MOVED');
    const patch = await call('PATCH', `/templates/${created.body.id}`, { items: [{ name: 'Gà', unit: 'con', quantity: 1 }] });
    expect(patch.status).toBe(400);
    expect(patch.body.code).toBe('ITEMS_MOVED');

    const list = await call('GET', '/templates');
    expect(list.body).toHaveLength(1);
    expect(list.body[0]).not.toHaveProperty('items');
  });

  it('rejects a duplicate template name', async () => {
    await call('POST', '/templates', { name: 'Mẫu Thử' });
    expect((await call('POST', '/templates', { name: 'MẪU THỬ' })).status).toBe(409);
  });
});
