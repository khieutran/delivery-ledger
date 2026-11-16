import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, loginToken } from './support/api';
import { testPool } from './support/db';
import { insertOrders } from './support/orders';
import { giveFullSchedule } from './support/schedules';

const pool = testPool();
const ADMIN_PHONE = '0900000641';
const A_PHONE = '0900000642';
const B_PHONE = '0900000643';

/** Ngày giao hôm nay theo giờ Việt Nam. */
const today = () => new Date(Date.now() + 7 * 3600_000).toISOString().slice(0, 10);

describe('a completed order is locked like an arrived one (Phase 6)', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let adminToken = '';
  let aToken = '';
  let adminId = '';
  let courierA = '';
  let courierB = '';
  const admin = () => apiCaller(server.url, () => adminToken);
  const a = () => apiCaller(server.url, () => aToken);

  beforeAll(async () => {
    server = await startServer();
  });
  afterAll(async () => {
    await clearOrderTestData();
    await server?.stop();
    await pool.end();
  });
  beforeEach(async () => {
    await clearOrderTestData();
    await clearAuthTestData();
    adminId = await createAuthUser({ phone: ADMIN_PHONE, role: 'ADMIN' });
    courierA = await createAuthUser({ phone: A_PHONE, role: 'COURIER' });
    await giveFullSchedule(courierA);
    courierB = await createAuthUser({ phone: B_PHONE, role: 'COURIER' });
    await giveFullSchedule(courierB);
    adminToken = await loginToken(server.url, ADMIN_PHONE, 'ADMIN_WEB');
    aToken = await loginToken(server.url, A_PHONE, 'COURIER_APP');
  });

  async function completedOrder(): Promise<string> {
    const [id] = await insertOrders(adminId, [{ date: today() }]);
    await admin()('POST', '/orders/assign', { orderIds: [id], assigneeId: courierA });
    await pool.query("UPDATE orders SET status = 'COMPLETED' WHERE id = $1", [id]);
    return id;
  }

  it('is not reassigned, unassigned, edited or cancelled', async () => {
    const id = await completedOrder();
    const moved = await admin()('POST', '/orders/assign', { orderIds: [id], assigneeId: courierB });
    expect(moved.body).toMatchObject({ assigned: [], skipped: [{ id, reason: 'COMPLETED' }] });
    const dropped = await admin()('POST', '/orders/unassign', { orderIds: [id] });
    expect(dropped.body).toMatchObject({ unassigned: [], skipped: [{ id, reason: 'COMPLETED' }] });
    const edited = await admin()('PATCH', `/orders/${id}`, { address: '99 Đường Khác' });
    expect(edited.status).toBe(409);
    expect(edited.body.code).toBe('ORDER_COMPLETED');
    const cancelled = await admin()('POST', `/orders/${id}/cancel`);
    expect(cancelled.status).toBe(409);
    expect(cancelled.body.code).toBe('ORDER_COMPLETED');
    const row = await pool.query<{ status: string; assignee_id: string }>('SELECT status, assignee_id FROM orders WHERE id = $1', [id]);
    expect(row.rows[0]).toEqual({ status: 'COMPLETED', assignee_id: courierA });
  });

  it('cannot be rejected by the courier, but stays in my orders and on my route', async () => {
    const id = await completedOrder();
    const rejected = await a()('POST', `/me/orders/${id}/reject`, { reason: 'Khách đổi ý' });
    expect(rejected.status).toBe(409);
    expect((await a()('GET', '/me/orders')).body.items.map((item: { id: string }) => item.id)).toContain(id);
    expect((await a()('GET', `/me/orders/${id}`)).body.status).toBe('COMPLETED');
    const route = await a()('GET', `/me/route?day=${today()}`);
    expect(route.body.stops.map((stop: { id: string }) => stop.id)).toContain(id);
  });

  it('can be filtered by the manager', async () => {
    const id = await completedOrder();
    const list = await admin()('GET', '/orders?status=COMPLETED');
    expect(list.status).toBe(200);
    expect(list.body.items.map((item: { id: string }) => item.id)).toEqual([id]);
  });
});
