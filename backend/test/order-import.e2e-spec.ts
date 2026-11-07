import { Pool } from 'pg';
import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, loginToken } from './support/api';
import { insertOrders } from './support/orders';

function row(overrides: Record<string, unknown> = {}) {
  return {
    customerName: 'chị Lan',
    phones: ['0900000101', '0900000501'],
    district: 'Tân Bình',
    address: '162 Hẻm 12 Đường Mẫu D',
    ceremonyDate: '2026-11-08',
    ceremonyTime: '15:00',
    packageName: 'Gói 1',
    priceVnd: 999000,
    templateName: 'Đầy tháng bé gái',
    depositVnd: 500000,
    note: 'Gói 1, đã cọc 500k, thêm 1 dĩa xôi',
    staffLabel: 'NV1',
    source: 'EXCEL',
    items: [{ name: 'Xôi gấc', unit: 'dĩa', quantity: 1 }],
    ...overrides,
  };
}

describe('order import', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let token = '';
  let adminId = '';
  let call: ReturnType<typeof apiCaller>;
  const pool = new Pool({ connectionString: process.env.TEST_DATABASE_URL });

  beforeAll(async () => {
    server = await startServer();
    call = apiCaller(server.url, () => token);
  });
  afterAll(async () => {
    await clearOrderTestData();
    await pool.end();
    await server?.stop();
  });
  beforeEach(async () => {
    await clearOrderTestData();
    await clearAuthTestData();
    adminId = await createAuthUser({ phone: '0900000721', role: 'ADMIN' });
    token = await loginToken(server.url, '0900000721', 'ADMIN_WEB');
  });

  it('flags rows that duplicate an existing open order by primary phone and date', async () => {
    await insertOrders(adminId, [
      { phone: '0900000101', date: '2026-11-08' },
      { phone: '0900000102', date: '2026-11-09', status: 'CANCELLED' },
    ]);
    const { status, body } = await call('POST', '/orders/import/check', {
      rows: [
        { phone: '0900000101', ceremonyDate: '2026-11-08' },
        { phone: '0900000101', ceremonyDate: '2026-11-09' },
        { phone: '0900000102', ceremonyDate: '2026-11-09' },
      ],
    });
    expect(status).toBe(200);
    expect(body).toEqual({ duplicates: [0] });
  });

  it('saves rows in one go with items, reuses a customer by phone and records the import', async () => {
    const { status, body } = await call('POST', '/orders/import', {
      fileName: 'don-hang-mau.xlsx',
      rowCount: 3,
      rows: [row(), row({ ceremonyDate: '2026-11-09', customerName: 'chị Lan (lần 2)' })],
    });
    expect(status).toBe(201);
    expect(body).toMatchObject({ saved: 2 });

    const orders = await pool.query(
      'SELECT o.source, o.import_id, o.phones, o.deposit_vnd, o.staff_label, count(i.id)::int AS items ' +
        'FROM orders o LEFT JOIN order_items i ON i.order_id = o.id GROUP BY o.id ORDER BY o.number',
    );
    expect(orders.rows).toHaveLength(2);
    expect(orders.rows[0]).toMatchObject({
      source: 'EXCEL',
      phones: ['0900000101', '0900000501'],
      deposit_vnd: 500000,
      staff_label: 'NV1',
      items: 1,
      import_id: body.importId,
    });
    const customers = await pool.query('SELECT count(*)::int AS n FROM customers');
    expect(customers.rows[0].n).toBe(1);
    const imports = await pool.query('SELECT file_name, row_count, saved_count, skipped_count FROM order_imports');
    expect(imports.rows).toEqual([{ file_name: 'don-hang-mau.xlsx', row_count: 3, saved_count: 2, skipped_count: 1 }]);
  });

  it('saves nothing when one row is invalid and names the row', async () => {
    const { status, body } = await call('POST', '/orders/import', {
      fileName: 'f.xlsx',
      rowCount: 2,
      rows: [row(), row({ depositVnd: 2000000 })],
    });
    expect(status).toBe(400);
    expect(body).toMatchObject({ code: 'VALIDATION_ERROR', row: 1 });
    expect(body.message).toMatch(/Dòng 2/);
    expect((await pool.query('SELECT count(*)::int AS n FROM orders')).rows[0].n).toBe(0);
  });

  it('rejects bad phones, districts, dates, times and sources', async () => {
    for (const bad of [
      { phones: [] },
      { phones: ['12345'] },
      { district: 'Hà Nội' },
      { ceremonyDate: '08/11/2026' },
      { ceremonyTime: '25:00' },
      { source: 'FAX' },
      { address: ' ' },
      { priceVnd: -1 },
    ]) {
      const response = await call('POST', '/orders/import', { fileName: 'f.xlsx', rowCount: 1, rows: [row(bad)] });
      expect({ bad, status: response.status }).toEqual({ bad, status: 400 });
    }
  });

  it('accepts 500 rows and rejects 501', async () => {
    const many = (count: number) =>
      Array.from({ length: count }, (_, index) => row({ phones: [`09${String(index).padStart(8, '0')}`] }));
    const ok = await call('POST', '/orders/import', { fileName: 'f.xlsx', rowCount: 500, rows: many(500) });
    expect(ok.status).toBe(201);
    expect(ok.body.saved).toBe(500);
    const tooMany = await call('POST', '/orders/import', { fileName: 'f.xlsx', rowCount: 501, rows: many(501) });
    expect(tooMany.status).toBe(400);
  });
});
