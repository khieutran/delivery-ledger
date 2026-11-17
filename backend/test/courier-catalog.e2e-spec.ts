import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, loginToken } from './support/api';
import { testPool } from './support/db';
import { giveFullSchedule } from './support/schedules';

// Tra cứu của nhân viên (specs/013 US2, US4, US5, contracts/api.md).
const JPEG = Buffer.concat([Buffer.from([0xff, 0xd8, 0xff, 0xe0]), Buffer.alloc(32, 7), Buffer.from([0xff, 0xd9])]);

describe('courier catalog (specs/013)', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let adminToken = '';
  let courierToken = '';
  let admin: ReturnType<typeof apiCaller>;
  let courier: ReturnType<typeof apiCaller>;

  const upload = async (id: string) =>
    (
      (await (
        await fetch(`${server.url}/templates/${id}/photos`, {
          method: 'POST',
          headers: { authorization: `Bearer ${adminToken}`, 'content-type': 'image/jpeg' },
          body: JPEG,
        })
      ).json()) as { id: string }
    ).id;

  beforeAll(async () => {
    server = await startServer();
    admin = apiCaller(server.url, () => adminToken);
    courier = apiCaller(server.url, () => courierToken);
  });
  afterAll(async () => {
    await clearOrderTestData();
    await server?.stop();
  });
  beforeEach(async () => {
    await clearOrderTestData();
    await clearAuthTestData();
    await createAuthUser({ phone: '0900000771', role: 'ADMIN' });
    await giveFullSchedule(await createAuthUser({ phone: '0900000772', role: 'COURIER' }));
    adminToken = await loginToken(server.url, '0900000771', 'ADMIN_WEB');
    courierToken = await loginToken(server.url, '0900000772', 'COURIER_APP');
  });

  describe('GET /me/templates/:id (US2)', () => {
    it('returns steps and photo ids in order, also for a retired template', async () => {
      const id = (await admin('POST', '/templates', { name: 'Cúng xe mới', steps: ['Trải khăn', 'Bày mâm'] })).body.id;
      const first = await upload(id);
      const second = await upload(id);
      await admin('PATCH', `/templates/${id}`, { isActive: false });

      const template = await courier('GET', `/me/templates/${id}`);
      expect(template.status).toBe(200);
      expect(template.body).toEqual({
        id,
        name: 'Cúng xe mới',
        steps: ['Trải khăn', 'Bày mâm'],
        photoIds: [first, second],
        isActive: false,
      });
    });

    it('the courier order carries the template and package ids to open them', async () => {
      const templateId = (await admin('POST', '/templates', { name: 'Cúng xe mới' })).body.id;
      const packageId = (await admin('POST', '/packages', { name: 'Gói Xe', priceVnd: 790000, items: [] })).body.id;
      const created = await admin('POST', '/orders', {
        customerName: 'Khách Demo Tra',
        phones: ['0900000203'],
        district: 'Quận 3',
        address: '12 Đường Mẫu T',
        ceremonyDate: '2026-11-20',
        ceremonyTime: '16:00',
        packageId,
        packageName: 'Gói Xe',
        priceVnd: 790000,
        templateId,
        templateName: 'Cúng xe mới',
        source: 'MANUAL',
        items: [],
      });
      expect(created.status).toBe(201);
      const courierId = (await courier('GET', '/me')).body.id;
      await admin('POST', '/orders/assign', { orderIds: [created.body.id], assigneeId: courierId });
      const mine = await courier('GET', `/me/orders/${created.body.id}`);
      expect(mine.body).toMatchObject({ packageId, templateId, templateName: 'Cúng xe mới' });
    });

    it('unknown or malformed id is 404', async () => {
      expect((await courier('GET', '/me/templates/00000000-0000-0000-0000-000000000000')).status).toBe(404);
      expect((await courier('GET', '/me/templates/abc')).status).toBe(404);
    });
  });

  describe('GET /me/catalog (US4, US5)', () => {
    it('active packages by sortOrder with items, active templates by name, and the company', async () => {
      const pool = testPool();
      try {
        await pool.query(
          "UPDATE company_settings SET name = 'Công ty Mẫu', address = '1 Đường Mẫu, Quận 1', phone = '0900000100'",
        );
      } finally {
        await pool.end();
      }
      const xe = (await admin('POST', '/packages', { name: 'Gói Xe', priceVnd: 790000, items: [] })).body.id;
      const one = (
        await admin('POST', '/packages', {
          name: 'Gói 1',
          priceVnd: 1000000,
          items: [{ name: 'Trái cây', unit: 'mâm', quantity: 1, note: '5 loại theo mùa' }],
        })
      ).body.id;
      const retired = (await admin('POST', '/packages', { name: 'Gói Cũ', priceVnd: 500000 })).body.id;
      await admin('PATCH', `/packages/${retired}`, { isActive: false });
      // Đặt thứ tự: Gói 1 trước Gói Xe.
      const order = testPool();
      try {
        await order.query('UPDATE packages SET sort_order = 1 WHERE id = $1', [xe]);
        await order.query('UPDATE packages SET sort_order = 0 WHERE id = $1', [one]);
      } finally {
        await order.end();
      }
      const nhaMoi = (await admin('POST', '/templates', { name: 'Nhà mới', steps: ['Bày mâm'] })).body.id;
      const xeMoi = (await admin('POST', '/templates', { name: 'Cúng xe mới' })).body.id;
      const photo = await upload(xeMoi);
      const old = (await admin('POST', '/templates', { name: 'Mẫu Cũ' })).body.id;
      await admin('PATCH', `/templates/${old}`, { isActive: false });

      const catalog = await courier('GET', '/me/catalog');
      expect(catalog.status).toBe(200);
      expect(catalog.body).toEqual({
        packages: [
          {
            id: one,
            name: 'Gói 1',
            priceVnd: 1000000,
            items: [{ name: 'Trái cây', unit: 'mâm', quantity: 1, note: '5 loại theo mùa' }],
          },
          { id: xe, name: 'Gói Xe', priceVnd: 790000, items: [] },
        ],
        templates: [
          { id: xeMoi, name: 'Cúng xe mới', steps: [], photoIds: [photo] },
          { id: nhaMoi, name: 'Nhà mới', steps: ['Bày mâm'], photoIds: [] },
        ],
        company: { name: 'Công ty Mẫu', address: '1 Đường Mẫu, Quận 1', phone: '0900000100' },
      });
    });
  });
});
