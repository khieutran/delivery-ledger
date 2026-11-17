import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, loginToken } from './support/api';
import { insertOrders } from './support/orders';
import { testPool } from './support/db';
import { giveFullSchedule } from './support/schedules';

const pool = testPool();
const ADMIN_PHONE = '0900000991';
const A_PHONE = '0900000992';
const B_PHONE = '0900000993';

async function row(id: string) {
  const result = await pool.query<{
    status: string;
    assignee_id: string | null;
    failed_contact_count: number;
    returned_by_id: string | null;
    return_reason: string | null;
  }>('SELECT status, assignee_id, failed_contact_count, returned_by_id, return_reason FROM orders WHERE id = $1', [id]);
  return result.rows[0];
}

describe('courier rejects an assigned order', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let adminToken = '';
  let aToken = '';
  let bToken = '';
  let adminId = '';
  let courierA = '';
  let courierB = '';
  const admin = () => apiCaller(server.url, () => adminToken);
  const a = () => apiCaller(server.url, () => aToken);
  const b = () => apiCaller(server.url, () => bToken);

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
    bToken = await loginToken(server.url, B_PHONE, 'COURIER_APP');
  });

  async function assignedTo(courier: string, count = 1): Promise<string[]> {
    const ids = await insertOrders(
      adminId,
      Array.from({ length: count }, () => ({})),
    );
    await admin()('POST', '/orders/assign', { orderIds: ids, assigneeId: courier });
    return ids;
  }

  it('returns an assigned or contacted order to the manager with the reason', async () => {
    const [held, contacted] = await assignedTo(courierA, 2);
    await pool.query("UPDATE orders SET status = 'CONTACTED', failed_contact_count = 2 WHERE id = $1", [contacted]);

    for (const id of [held, contacted]) {
      const response = await a()('POST', `/me/orders/${id}/reject`, { reason: '  Trùng giờ đơn chị Lan  ' });
      expect(response.status).toBe(200);
      expect(await row(id)).toEqual({
        status: 'NEW',
        assignee_id: null,
        failed_contact_count: 0,
        returned_by_id: courierA,
        return_reason: 'Trùng giờ đơn chị Lan',
      });
    }
    expect((await a()('GET', '/me/orders?from=2026-11-01&to=2026-12-31')).body.items).toEqual([]);

    const detail = (await admin()('GET', `/orders/${held}`)).body;
    expect(detail.returned).toEqual({
      by: { id: courierA, fullName: 'Người Mẫu' },
      at: expect.any(String),
      reason: 'Trùng giờ đơn chị Lan',
    });
    expect(detail.events[0]).toMatchObject({
      type: 'REJECTED',
      actor: { id: courierA },
      from: { id: courierA },
      note: 'Trùng giờ đơn chị Lan',
    });
  });

  it('lists returned orders and clears the mark when assigned again or cancelled', async () => {
    const [first, second, other] = await assignedTo(courierA, 3);
    await a()('POST', `/me/orders/${first}/reject`, { reason: 'Quá xa' });
    await a()('POST', `/me/orders/${second}/reject`, { reason: 'Bận việc riêng' });
    void other;

    const returned = (await admin()('GET', '/orders?returned=true')).body.items;
    expect(returned.map((order: { id: string }) => order.id).sort()).toEqual([first, second].sort());
    expect(returned[0].returned.reason).toEqual(expect.any(String));
    expect((await admin()('GET', '/orders?returned=maybe')).status).toBe(400);

    await admin()('POST', '/orders/assign', { orderIds: [first], assigneeId: courierB });
    await admin()('POST', `/orders/${second}/cancel`);
    expect((await row(first)).returned_by_id).toBeNull();
    expect((await row(second)).returned_by_id).toBeNull();
    expect((await admin()('GET', '/orders?returned=true')).body.items).toEqual([]);
  });

  it('requires a reason of 3 to 500 characters', async () => {
    const [id] = await assignedTo(courierA);
    for (const body of [{}, { reason: '' }, { reason: '  ab ' }, { reason: 'x'.repeat(501) }, { reason: 5 }]) {
      expect((await a()('POST', `/me/orders/${id}/reject`, body)).status).toBe(400);
    }
    expect((await row(id)).status).toBe('ASSIGNED');
  });

  it('refuses orders of someone else, unassigned or cancelled', async () => {
    const [mine] = await assignedTo(courierA);
    const [fresh] = await insertOrders(adminId, [{}]);
    expect((await b()('POST', `/me/orders/${mine}/reject`, { reason: 'Không phải của tôi' })).status).toBe(404);
    expect((await a()('POST', `/me/orders/${fresh}/reject`, { reason: 'Chưa chia' })).status).toBe(404);
    expect((await a()('POST', '/me/orders/khong-phai-id/reject', { reason: 'Sai mã' })).status).toBe(404);

    await admin()('POST', `/orders/${mine}/cancel`);
    const cancelled = await a()('POST', `/me/orders/${mine}/reject`, { reason: 'Đã hủy rồi' });
    expect(cancelled.status).toBe(409);
    expect(cancelled.body.code).toBe('ORDER_CANCELLED');
    expect((await admin()('POST', `/me/orders/${mine}/reject`, { reason: 'Quản lý' })).status).toBe(403);
  });
});
