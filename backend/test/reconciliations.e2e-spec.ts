import { randomUUID } from 'node:crypto';
import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, loginToken } from './support/api';
import { completeBody, uploadReport } from './support/completion';
import { testPool } from './support/db';
import { insertOrders } from './support/orders';

const pool = testPool();
const today = () => new Date(Date.now() + 7 * 3600_000).toISOString().slice(0, 10);
const BANK = { bankBin: '970436', bankAccount: '0123456789', bankAccountName: 'CONG TY MAU' };

describe('reconciliation tickets (Phase 6 US4)', () => {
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
      await pool.query("UPDATE company_settings SET bank_bin = '', bank_account = '', bank_account_name = ''");
    } finally {
      await pool.end();
    }
  });
  beforeEach(async () => {
    await clearOrderTestData();
    await clearAuthTestData();
    await pool.query('UPDATE company_settings SET bank_bin = $1, bank_account = $2, bank_account_name = $3', Object.values(BANK));
    adminId = await createAuthUser({ phone: '0900000701', role: 'ADMIN' });
    courierId = await createAuthUser({ phone: '0900000702', role: 'COURIER' });
    adminToken = await loginToken(server.url, '0900000701', 'ADMIN_WEB');
    courierToken = await loginToken(server.url, '0900000702', 'COURIER_APP');
  });

  /** Đơn đã tới của nhân viên (giá 1.000.000đ, cọc 0), chốt tuyến theo thứ tự; km GPS theo [meters]. */
  async function arrived(meters: number[]): Promise<string[]> {
    const day = today();
    const ids = await insertOrders(adminId, meters.map((_, index) => ({ date: day, time: `0${8 + index}:00`, price: 1000000 })));
    await pool.query("UPDATE orders SET status = 'CONTACTED', assignee_id = $2, assigned_at = now() WHERE id = ANY($1)", [
      ids,
      courierId,
    ]);
    await courier()('POST', '/me/route/confirm', { day, orderIds: ids });
    for (const [index, id] of ids.entries()) {
      await pool.query(
        `INSERT INTO runs (id, order_id, courier_id, started_at, arrived_at, gps_meters) VALUES ($1, $2, $3, now(), now(), $4)`,
        [randomUUID(), id, courierId, meters[index]],
      );
    }
    await pool.query("UPDATE orders SET status = 'ARRIVED' WHERE id = ANY($1)", [ids]);
    return ids;
  }

  async function complete(id: string, payment: Record<string, unknown>) {
    const photos = await uploadReport(courier(), id);
    let extra = {};
    if (payment.method === 'TRANSFER') {
      const [shot] = await uploadReport(courier(), id, ['TRANSFER']);
      extra = { transferPhotoId: shot };
    }
    const response = await courier()('POST', `/me/orders/${id}/complete`, completeBody(photos, { ...payment, ...extra }));
    expect(response.status).toBe(200);
  }

  /** Kịch bản spec US4: 2 đơn tiền mặt 1.800.000đ, 1 chuyển khoản, công 337.000đ, đã chốt ca. */
  async function closedShift(): Promise<{ ids: string[]; shiftId: string }> {
    const ids = await arrived([12000, 18400, 5000]);
    await complete(ids[0], { method: 'CASH', cashVnd: 1000000 });
    await complete(ids[1], { method: 'TRANSFER', cashVnd: 0 });
    await complete(ids[2], { method: 'CASH', cashVnd: 800000, note: 'Khách trả thiếu' });
    const shiftId = randomUUID();
    expect((await courier()('POST', '/me/shifts', { id: shiftId })).status).toBe(201);
    return { ids, shiftId };
  }

  const ticket = (orderIds: string[], overrides: Record<string, unknown> = {}) => ({
    id: randomUUID(),
    orderIds,
    receivedVnd: 1463000,
    transfersChecked: true,
    ...overrides,
  });

  it('previews the totals of the ticked orders, computed by the server', async () => {
    const { ids } = await closedShift();
    const preview = await admin()('POST', '/reconciliations/preview', { orderIds: ids });
    expect(preview.status).toBe(200);
    expect(preview.body).toEqual({
      orderCount: 3,
      cashVnd: 1800000,
      transferCount: 1,
      transferVnd: 1000000,
      wageVnd: 337000,
      dueVnd: 1463000,
      unshiftedCount: 0,
      alreadyReconciled: [],
    });
  });

  it('flags orders the courier has not closed in a shift yet', async () => {
    const [a] = await arrived([12000]);
    await complete(a, { method: 'CASH', cashVnd: 1000000 });
    const preview = await admin()('POST', '/reconciliations/preview', { orderIds: [a] });
    expect(preview.body).toMatchObject({ orderCount: 1, unshiftedCount: 1, dueVnd: 880000 });
  });

  it('creates a numbered ticket, marks the orders and the shift reconciled; the same id twice makes one ticket', async () => {
    const { ids, shiftId } = await closedShift();
    const body = ticket(ids);
    const created = await admin()('POST', '/reconciliations', body);
    expect(created.status).toBe(201);
    expect(created.body).toMatchObject({
      id: body.id,
      number: expect.any(Number),
      createdBy: { id: adminId, fullName: expect.any(String) },
      orderCount: 3,
      cashVnd: 1800000,
      transferCount: 1,
      transferVnd: 1000000,
      wageVnd: 337000,
      dueVnd: 1463000,
      receivedVnd: 1463000,
      note: '',
    });
    expect(created.body.orders.map((order: { id: string }) => order.id).sort()).toEqual([...ids].sort());
    expect(created.body.orders[0]).toMatchObject({ code: expect.stringMatching(/^DH/), courier: { id: courierId } });

    const again = await admin()('POST', '/reconciliations', body);
    expect(again.status).toBe(200);
    expect(again.body.number).toBe(created.body.number);
    expect((await pool.query('SELECT count(*)::int AS n FROM reconciliations')).rows[0].n).toBe(1);

    const events = await pool.query("SELECT order_id FROM order_events WHERE type = 'RECONCILED'");
    expect(events.rows.map((row) => row.order_id).sort()).toEqual([...ids].sort());
    const detail = await admin()('GET', `/orders/${ids[0]}`);
    expect(detail.body.reconciliation).toEqual({ id: body.id, number: created.body.number });
    expect((await courier()('GET', '/me/shifts')).body.items[0]).toMatchObject({ id: shiftId, reconciled: true });

    const second = await admin()('POST', '/reconciliations', ticket([ids[0]], { receivedVnd: 0, note: 'x' }));
    expect(second.status).toBe(409);
    expect(second.body.code).toBe('ALREADY_RECONCILED');
    expect(second.body.orderIds).toEqual([ids[0]]);
  });

  it('numbers tickets in order and keeps a shift waiting until all its orders are ticketed', async () => {
    const { ids, shiftId } = await closedShift();
    const first = await admin()('POST', '/reconciliations', ticket([ids[0]], { receivedVnd: 880000 }));
    expect(first.status).toBe(201);
    expect((await courier()('GET', '/me/shifts')).body.items[0]).toMatchObject({ id: shiftId, reconciled: false });
    const second = await admin()('POST', '/reconciliations', ticket([ids[1], ids[2]], { receivedVnd: 583000 }));
    expect(second.status).toBe(201);
    expect(second.body.number).toBe(first.body.number + 1);
    expect((await courier()('GET', '/me/shifts')).body.items[0]).toMatchObject({ reconciled: true });
  });

  it('rejects the whole ticket when one order is already in another ticket', async () => {
    const { ids } = await closedShift();
    await admin()('POST', '/reconciliations', ticket([ids[0]], { receivedVnd: 880000 }));
    const mixed = await admin()('POST', '/reconciliations', ticket(ids));
    expect(mixed.status).toBe(409);
    expect(mixed.body.orderIds).toEqual([ids[0]]);
    const linked = await pool.query('SELECT count(*)::int AS n FROM order_completions WHERE reconciliation_id IS NOT NULL');
    expect(linked.rows[0].n).toBe(1);
    const preview = await admin()('POST', '/reconciliations/preview', { orderIds: ids });
    expect(preview.body.alreadyReconciled).toEqual([ids[0]]);
  });

  it('checks the input: completed orders only, a note when the amount differs, transfers checked', async () => {
    const { ids } = await closedShift();
    const [open] = await insertOrders(adminId, [{}]);
    const notDone = await admin()('POST', '/reconciliations', ticket([ids[0], open]));
    expect(notDone.status).toBe(400);
    expect(notDone.body.code).toBe('ORDER_NOT_COMPLETED');
    expect((await admin()('POST', '/reconciliations/preview', { orderIds: [open] })).body.code).toBe('ORDER_NOT_COMPLETED');

    const differs = await admin()('POST', '/reconciliations', ticket(ids, { receivedVnd: 1400000 }));
    expect(differs.status).toBe(400);
    expect(differs.body.code).toBe('VALIDATION_ERROR');
    expect((await admin()('POST', '/reconciliations', ticket(ids, { transfersChecked: false }))).status).toBe(400);
    expect((await admin()('POST', '/reconciliations', ticket([]))).status).toBe(400);
    expect((await admin()('POST', '/reconciliations', ticket(ids, { receivedVnd: 1.5 }))).status).toBe(400);
    expect((await admin()('POST', '/reconciliations', { ...ticket(ids), id: 'x' })).status).toBe(400);
    expect((await pool.query('SELECT count(*)::int AS n FROM reconciliations')).rows[0].n).toBe(0);

    const noted = await admin()('POST', '/reconciliations', ticket(ids, { receivedVnd: 1400000, note: 'Thiếu 63.000đ, nộp sau' }));
    expect(noted.status).toBe(201);
    expect(noted.body).toMatchObject({ receivedVnd: 1400000, note: 'Thiếu 63.000đ, nộp sau' });
  });

  it('allows a negative amount due: the company pays the courier', async () => {
    const [a] = await arrived([12000]);
    await complete(a, { method: 'TRANSFER', cashVnd: 0 });
    await courier()('POST', '/me/shifts', { id: randomUUID() });
    const created = await admin()('POST', '/reconciliations', ticket([a], { receivedVnd: -120000 }));
    expect(created.status).toBe(201);
    expect(created.body).toMatchObject({ cashVnd: 0, wageVnd: 120000, dueVnd: -120000, receivedVnd: -120000 });
  });

  it('lists tickets newest first and shows one ticket with its orders', async () => {
    const { ids } = await closedShift();
    const first = await admin()('POST', '/reconciliations', ticket([ids[0]], { receivedVnd: 880000 }));
    const second = await admin()('POST', '/reconciliations', ticket([ids[1], ids[2]], { receivedVnd: 583000 }));
    const list = await admin()('GET', '/reconciliations');
    expect(list.status).toBe(200);
    expect(list.body.items.map((item: { id: string }) => item.id)).toEqual([second.body.id, first.body.id]);
    expect(list.body.items[0]).toMatchObject({ orderCount: 2, dueVnd: 583000, receivedVnd: 583000, createdBy: { id: adminId } });
    expect(list.body.items[0].orders).toBeUndefined();
    const one = await admin()('GET', `/reconciliations/${first.body.id}`);
    expect(one.body.orders).toHaveLength(1);
    expect((await admin()('GET', `/reconciliations/${randomUUID()}`)).status).toBe(404);
  });

  it('filters completed orders by reconciliation and lists closed shifts for the manager', async () => {
    const { ids, shiftId } = await closedShift();
    await admin()('POST', '/reconciliations', ticket([ids[0]], { receivedVnd: 880000 }));
    const open = await admin()('GET', `/orders?status=COMPLETED&reconciled=false&assignee=${courierId}`);
    expect(open.status).toBe(200);
    expect(open.body.items.map((item: { id: string }) => item.id).sort()).toEqual([ids[1], ids[2]].sort());
    expect(open.body.items.find((item: { id: string }) => item.id === ids[1])).toMatchObject({
      // Trang quản lý đọc mục này như bản hoàn thành: phải có giờ hoàn thành (lỗi danh sách đơn không tải được).
      completion: { completedAt: expect.any(String), method: 'TRANSFER', cashVnd: 0, transferVnd: 1000000, note: '' },
      wageVnd: 117000,
      shiftId,
      reconciliationNumber: null,
    });
    const done = await admin()('GET', '/orders?reconciled=true');
    expect(done.body.items.map((item: { id: string }) => item.id)).toEqual([ids[0]]);
    expect(done.body.items[0].reconciliationNumber).toEqual(expect.any(Number));
    expect((await admin()('GET', '/orders?reconciled=maybe')).status).toBe(400);

    const shifts = await admin()('GET', `/shifts?courierId=${courierId}&from=${today()}&to=${today()}`);
    expect(shifts.status).toBe(200);
    expect(shifts.body.items).toEqual([
      expect.objectContaining({
        id: shiftId,
        courier: { id: courierId, fullName: expect.any(String) },
        orderCount: 3,
        cashVnd: 1800000,
        wageVnd: 337000,
        dueVnd: 1463000,
        reconciled: false,
      }),
    ]);
    expect((await admin()('GET', '/shifts?from=2020-01-01&to=2020-01-02')).body.items).toEqual([]);
  });

  it('is for managers only', async () => {
    expect((await courier()('POST', '/reconciliations/preview', { orderIds: [randomUUID()] })).status).toBe(403);
    expect((await courier()('POST', '/reconciliations', ticket([randomUUID()]))).status).toBe(403);
    expect((await courier()('GET', '/reconciliations')).status).toBe(403);
    expect((await courier()('GET', '/shifts')).status).toBe(403);
  });
});
