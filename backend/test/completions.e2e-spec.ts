import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, loginToken } from './support/api';
import { completeBody, photoBody, uploadReport } from './support/completion';
import { testPool } from './support/db';
import { insertOrders } from './support/orders';

const pool = testPool();
const BANK = { bankBin: '970436', bankAccount: '0123456789', bankAccountName: 'CONG TY MAU' };

describe('completing an order (Phase 6)', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let tokens: Record<'admin' | 'a' | 'b', string>;
  let orderId = '';
  let adminId = '';
  let courierA = '';
  const call = (who: keyof typeof tokens) => apiCaller(server.url, () => tokens[who]);
  const complete = (body: Record<string, unknown>, who: keyof typeof tokens = 'a', id = orderId) =>
    call(who)('POST', `/me/orders/${id}/complete`, body);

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
    await pool.query(
      'UPDATE company_settings SET bank_bin = $1, bank_account = $2, bank_account_name = $3',
      Object.values(BANK),
    );
    adminId = await createAuthUser({ phone: '0900000671', role: 'ADMIN' });
    courierA = await createAuthUser({ phone: '0900000672', role: 'COURIER' });
    await createAuthUser({ phone: '0900000673', role: 'COURIER' });
    tokens = {
      admin: await loginToken(server.url, '0900000671', 'ADMIN_WEB'),
      a: await loginToken(server.url, '0900000672', 'COURIER_APP'),
      b: await loginToken(server.url, '0900000673', 'COURIER_APP'),
    };
    [orderId] = await insertOrders(adminId, [{ price: 1500000 }]);
    await pool.query(
      "UPDATE orders SET status = 'ARRIVED', deposit_vnd = 500000, assignee_id = $2, assigned_at = now() WHERE id = $1",
      [orderId, courierA],
    );
  });

  it('completes with three photos and cash: order COMPLETED, event recorded, amount due = price − deposit', async () => {
    const photos = await uploadReport(call('a'), orderId);
    const body = completeBody(photos);
    const response = await complete(body);
    expect(response.status).toBe(200);
    expect(response.body).toMatchObject({
      id: orderId,
      status: 'COMPLETED',
      priceVnd: 1500000,
      dueVnd: 1000000,
      completion: {
        completedAt: body.completedAt,
        method: 'CASH',
        cashVnd: 1000000,
        transferVnd: 0,
        note: '',
      },
    });
    expect(response.body.completion.photos.map((photo: { kind: string }) => photo.kind).sort()).toEqual([
      'AFTER',
      'BEFORE',
      'OVERVIEW',
    ]);
    const event = await pool.query("SELECT actor_id FROM order_events WHERE order_id = $1 AND type = 'COMPLETED'", [orderId]);
    expect(event.rows).toEqual([{ actor_id: courierA }]);
    const linked = await pool.query('SELECT count(*)::int AS n FROM completion_photos WHERE completion_id = $1', [body.id]);
    expect(linked.rows[0].n).toBe(3);

    // Tab Đang giao lấy đơn từ tuyến: tuyến cũng phải có bản hoàn thành (lỗi tìm thấy khi chạy máy ảo).
    const day = (await pool.query("SELECT to_char(ceremony_date, 'YYYY-MM-DD') AS d FROM orders WHERE id = $1", [orderId])).rows[0].d;
    const route = await call('a')('GET', `/me/route?day=${day}`);
    expect(route.body.stops.find((stop: { id: string }) => stop.id === orderId)).toMatchObject({
      status: 'COMPLETED',
      completion: { completedAt: body.completedAt, method: 'CASH' },
    });

    const mine = await call('a')('GET', `/me/orders/${orderId}`);
    expect(mine.body).toMatchObject({ status: 'COMPLETED', dueVnd: 1000000, completion: { method: 'CASH' } });
    const forAdmin = await call('admin')('GET', `/orders/${orderId}`);
    expect(forAdmin.body.completion).toMatchObject({ method: 'CASH', cashVnd: 1000000 });
    expect(forAdmin.body.completion.photos).toHaveLength(3);
  });

  it('returns the same result when the app sends the same completion again, and refuses a second one', async () => {
    const photos = await uploadReport(call('a'), orderId);
    const body = completeBody(photos);
    expect((await complete(body)).status).toBe(200);
    const again = await complete(body);
    expect(again.status).toBe(200);
    expect(again.body.completion.completedAt).toBe(body.completedAt);
    const other = await complete(completeBody(photos));
    expect(other.status).toBe(409);
    expect(other.body.code).toBe('ORDER_ALREADY_COMPLETED');
    expect((await pool.query('SELECT count(*)::int AS n FROM order_completions')).rows[0].n).toBe(1);
  });

  it('requires one photo of each kind: before, after, overview; at most five report photos', async () => {
    const two = await uploadReport(call('a'), orderId, ['BEFORE', 'AFTER']);
    const missing = await complete(completeBody(two));
    expect(missing.status).toBe(400);
    expect(missing.body.code).toBe('PHOTOS_MISSING');
    const six = await uploadReport(call('a'), orderId, ['BEFORE', 'AFTER', 'OVERVIEW', 'EXTRA', 'EXTRA', 'EXTRA']);
    expect((await complete(completeBody(six))).body.code).toBe('PHOTOS_MISSING');
    expect((await complete(completeBody([...two, '9c0ffee0-0000-4000-8000-000000000002']))).body.code).toBe(
      'PHOTOS_MISSING',
    );
    expect((await pool.query('SELECT status FROM orders WHERE id = $1', [orderId])).rows[0].status).toBe('ARRIVED');
  });

  it('checks the payment: note when cash differs, NONE only when nothing is due', async () => {
    const photos = await uploadReport(call('a'), orderId);
    const short = await complete(completeBody(photos, { cashVnd: 950000 }));
    expect(short.status).toBe(400);
    expect(short.body.code).toBe('PAYMENT_INVALID');
    expect((await complete(completeBody(photos, { method: 'NONE', cashVnd: 0 }))).body.code).toBe('PAYMENT_INVALID');
    expect((await complete(completeBody(photos, { cashVnd: -1 }))).status).toBe(400);
    const noted = await complete(completeBody(photos, { cashVnd: 950000, note: 'Khách trả thiếu 50.000đ' }));
    expect(noted.status).toBe(200);
    expect(noted.body.completion).toMatchObject({ cashVnd: 950000, note: 'Khách trả thiếu 50.000đ' });
  });

  it('lets an order with nothing left to pay complete with NONE', async () => {
    await pool.query('UPDATE orders SET deposit_vnd = price_vnd WHERE id = $1', [orderId]);
    const photos = await uploadReport(call('a'), orderId);
    const done = await complete(completeBody(photos, { method: 'NONE', cashVnd: 0 }));
    expect(done.status).toBe(200);
    expect(done.body).toMatchObject({ dueVnd: 0, completion: { method: 'NONE', cashVnd: 0, transferVnd: 0 } });
  });

  it('needs a transfer screenshot and a company bank account for TRANSFER', async () => {
    const photos = await uploadReport(call('a'), orderId);
    expect((await complete(completeBody(photos, { method: 'TRANSFER', cashVnd: 0 }))).body.code).toBe('PAYMENT_INVALID');
    const shot = photoBody('TRANSFER');
    await call('a')('POST', `/me/orders/${orderId}/photos`, shot);
    await pool.query("UPDATE company_settings SET bank_bin = '', bank_account = '', bank_account_name = ''");
    const noBank = await complete(completeBody(photos, { method: 'TRANSFER', cashVnd: 0, transferPhotoId: shot.id }));
    expect(noBank.body.code).toBe('PAYMENT_INVALID');
    await pool.query('UPDATE company_settings SET bank_bin = $1, bank_account = $2, bank_account_name = $3', Object.values(BANK));
    const paid = await complete(completeBody(photos, { method: 'TRANSFER', cashVnd: 0, transferPhotoId: shot.id }));
    expect(paid.status).toBe(200);
    expect(paid.body.completion).toMatchObject({ method: 'TRANSFER', cashVnd: 0, transferVnd: 1000000 });
    expect(paid.body.completion.photos.map((photo: { kind: string }) => photo.kind)).toContain('TRANSFER');
  });

  it('refuses orders that are not mine or not arrived', async () => {
    const photos = await uploadReport(call('a'), orderId);
    expect((await complete(completeBody(photos), 'b')).status).toBe(404);
    await pool.query("UPDATE orders SET status = 'ON_THE_WAY' WHERE id = $1", [orderId]);
    const early = await complete(completeBody(photos));
    expect(early.status).toBe(409);
    expect(early.body.code).toBe('ORDER_NOT_ARRIVED');
    expect((await call('admin')('POST', `/me/orders/${orderId}/complete`, completeBody(photos))).status).toBe(403);
  });

  it('shows the amount due on my orders before completing', async () => {
    const list = await call('a')('GET', '/me/orders?from=2026-11-01&to=2026-11-30');
    expect(list.body.items.find((item: { id: string }) => item.id === orderId)).toMatchObject({
      priceVnd: 1500000,
      depositVnd: 500000,
      dueVnd: 1000000,
      completion: null,
    });
  });
});
