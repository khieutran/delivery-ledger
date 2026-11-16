import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, loginToken } from './support/api';
import { insertOrders } from './support/orders';
import { testPool } from './support/db';
import { giveFullSchedule } from './support/schedules';

// Hàng chuẩn của gói chụp vào đơn và nhãn so sánh (specs/013 US1, FR-002..FR-004, contracts/api.md).
const ADMIN_PHONE = '0900000741';
const COURIER_PHONE = '0900000742';

const STANDARD = [
  { name: 'Trái cây', unit: 'mâm', quantity: 1, note: '' },
  { name: 'Hoa cúng', unit: 'bình', quantity: 1, note: '' },
  { name: 'Nhang đèn', unit: 'bộ', quantity: 1, note: '' },
];

describe('order standard items (specs/013 US1)', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let adminToken = '';
  let courierToken = '';
  let adminId = '';
  let courierId = '';
  let admin: ReturnType<typeof apiCaller>;
  let courier: ReturnType<typeof apiCaller>;
  const pool = testPool();
  let packageId = '';
  let otherPackageId = '';

  const order = (overrides: Record<string, unknown> = {}) => ({
    customerName: 'Khách Demo Hà',
    phones: ['0900000201'],
    district: 'Quận 3',
    address: '12 Đường Mẫu H',
    ceremonyDate: '2026-11-20',
    ceremonyTime: '16:00',
    packageId,
    packageName: 'Gói 1',
    priceVnd: 1000000,
    templateName: 'Cúng xe mới',
    source: 'MANUAL',
    items: [
      { name: 'Trái cây', unit: 'mâm', quantity: 2, note: 'có thanh long' },
      { name: 'Nhang đèn', unit: 'bộ', quantity: 1 },
      { name: 'Xôi gấc', unit: 'đĩa', quantity: 1 },
    ],
    ...overrides,
  });

  beforeAll(async () => {
    server = await startServer();
    admin = apiCaller(server.url, () => adminToken);
    courier = apiCaller(server.url, () => courierToken);
  });
  afterAll(async () => {
    await clearOrderTestData();
    await pool.end();
    await server?.stop();
  });
  beforeEach(async () => {
    await clearOrderTestData();
    await clearAuthTestData();
    adminId = await createAuthUser({ phone: ADMIN_PHONE, role: 'ADMIN' });
    courierId = await createAuthUser({ phone: COURIER_PHONE, role: 'COURIER' });
    await giveFullSchedule(courierId);
    adminToken = await loginToken(server.url, ADMIN_PHONE, 'ADMIN_WEB');
    courierToken = await loginToken(server.url, COURIER_PHONE, 'COURIER_APP');
    packageId = (await admin('POST', '/packages', { name: 'Gói 1', priceVnd: 1000000, items: STANDARD })).body.id;
    otherPackageId = (
      await admin('POST', '/packages', {
        name: 'Gói 2',
        priceVnd: 1990000,
        items: [{ name: 'Gà luộc', unit: 'con', quantity: 1 }],
      })
    ).body.id;
  });

  const expectedDiff = {
    standardPackageName: 'Gói 1',
    standardPriceVnd: 1000000,
    standardItems: STANDARD,
    removedItems: [{ name: 'Hoa cúng', unit: 'bình', quantity: 1, note: '' }],
    added: 1,
    removed: 1,
    changed: 1,
    matchesStandard: false,
  };

  it('snapshots the package standard on create and returns item labels', async () => {
    const created = await admin('POST', '/orders', order());
    expect(created.status).toBe(201);
    expect(created.body.items).toEqual([
      { name: 'Trái cây', unit: 'mâm', quantity: 2, note: 'có thanh long', change: 'CHANGED', fromQuantity: 1, fromUnit: 'mâm' },
      { name: 'Nhang đèn', unit: 'bộ', quantity: 1, note: '', change: null },
      { name: 'Xôi gấc', unit: 'đĩa', quantity: 1, note: '', change: 'ADDED' },
    ]);
    expect(created.body.itemDiff).toEqual(expectedDiff);

    const detail = await admin('GET', `/orders/${created.body.id}`);
    expect(detail.body.itemDiff).toEqual(expectedDiff);

    const list = await admin('GET', '/orders?from=2026-11-20&to=2026-11-20');
    expect(list.status).toBe(200);
    expect(list.body.items[0]).not.toHaveProperty('itemDiff');
  });

  it('keeps the snapshot when the package standard changes or the package retires', async () => {
    const created = await admin('POST', '/orders', order());
    await admin('PATCH', `/packages/${packageId}`, {
      isActive: false,
      items: [{ name: 'Bánh bao', unit: 'cái', quantity: 6 }],
    });
    const detail = await admin('GET', `/orders/${created.body.id}`);
    expect(detail.body.itemDiff).toEqual(expectedDiff);
  });

  it('snapshots again when PATCH changes the package, clears when the package is removed', async () => {
    const created = await admin('POST', '/orders', order());
    const moved = await admin('PATCH', `/orders/${created.body.id}`, {
      packageId: otherPackageId,
      packageName: 'Gói 2',
      items: [{ name: 'Gà luộc', unit: 'con', quantity: 1 }],
    });
    expect(moved.status).toBe(200);
    expect(moved.body.itemDiff).toMatchObject({
      standardPackageName: 'Gói 2',
      standardPriceVnd: 1990000,
      matchesStandard: true,
    });

    const cleared = await admin('PATCH', `/orders/${created.body.id}`, { packageId: null, packageName: 'Gói tự chọn' });
    expect(cleared.status).toBe(200);
    expect(cleared.body.itemDiff).toBeNull();
  });

  it('snapshots on Excel import too', async () => {
    const saved = await admin('POST', '/orders/import', {
      fileName: 'don-mau.xlsx',
      rowCount: 1,
      rows: [{ ...order(), source: 'EXCEL' }],
    });
    expect(saved.status).toBe(201);
    const stored = await pool.query<{ standard_items: unknown }>('SELECT standard_items FROM orders');
    expect(stored.rows[0].standard_items).toEqual({ packageName: 'Gói 1', priceVnd: 1000000, items: STANDARD });
  });

  it('an order created before Phase 9 has no comparison', async () => {
    const [legacy] = await insertOrders(adminId, [{ date: '2026-11-20' }]);
    const detail = await admin('GET', `/orders/${legacy}`);
    expect(detail.status).toBe(200);
    expect(detail.body.itemDiff).toBeNull();
  });

  it('the courier gets the same labels on their order', async () => {
    const created = await admin('POST', '/orders', order());
    expect((await admin('POST', '/orders/assign', { orderIds: [created.body.id], assigneeId: courierId })).status).toBe(
      200,
    );
    const mine = await courier('GET', `/me/orders/${created.body.id}`);
    expect(mine.status).toBe(200);
    expect(mine.body.itemDiff).toEqual(expectedDiff);
    expect(mine.body.items[0]).toMatchObject({ change: 'CHANGED', fromQuantity: 1, fromUnit: 'mâm' });
  });
});
