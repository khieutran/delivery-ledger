import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, fastestMs, loginToken } from './support/api';
import { insertManyOrders, insertOrders } from './support/orders';
import { testPool } from './support/db';
import { giveFullSchedule } from './support/schedules';

const pool = testPool();
const ADMIN_PHONE = '0900000961';
const A_PHONE = '0900000962';
const B_PHONE = '0900000963';
const LOCKED_PHONE = '0900000964';

async function orderRow(id: string) {
  const result = await pool.query<{ status: string; assignee_id: string | null; failed_contact_count: number }>(
    'SELECT status, assignee_id, failed_contact_count FROM orders WHERE id = $1',
    [id],
  );
  return result.rows[0];
}

async function events(id: string): Promise<string[]> {
  const result = await pool.query<{ type: string }>(
    'SELECT type FROM order_events WHERE order_id = $1 ORDER BY recorded_at, created_at',
    [id],
  );
  return result.rows.map((row) => row.type);
}

async function notifications(): Promise<{ to: string; kind: string; title: string; status: string }[]> {
  // Gửi chạy nền: chờ tới khi không còn dòng PENDING.
  for (let attempt = 0; attempt < 50; attempt++) {
    const pending = await pool.query("SELECT 1 FROM notifications WHERE status = 'PENDING'");
    if (pending.rowCount === 0) break;
    await new Promise((resolve) => setTimeout(resolve, 50));
  }
  const result = await pool.query<{ to: string; kind: string; title: string; status: string }>(
    `SELECT u.phone AS "to", n.kind, n.title, n.status FROM notifications n JOIN users u ON u.id = n.recipient_id
     ORDER BY n.created_at, n.kind`,
  );
  return result.rows;
}

describe('assign orders to couriers', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let adminToken = '';
  let adminId = '';
  let courierA = '';
  let courierB = '';
  let lockedId = '';
  const admin = () => apiCaller(server.url, () => adminToken);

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
    lockedId = await createAuthUser({ phone: LOCKED_PHONE, role: 'COURIER', isActive: false });
    adminToken = await loginToken(server.url, ADMIN_PHONE, 'ADMIN_WEB');
    // Máy của A để thông báo có nơi nhận.
    const tokenA = await loginToken(server.url, A_PHONE, 'COURIER_APP');
    await apiCaller(server.url, () => tokenA)('POST', '/me/devices', { token: 'device-a', platform: 'ANDROID' });
  });

  it('assigns several orders, skips cancelled and unknown ones, sends one grouped notification', async () => {
    const [first, second, cancelled] = await insertOrders(adminId, [
      { district: 'Thủ Đức', date: '2026-11-12' },
      { district: 'Quận 7', date: '2026-11-13' },
      { status: 'CANCELLED' },
    ]);
    const missing = '00000000-0000-4000-8000-000000000000';

    const response = await admin()('POST', '/orders/assign', {
      orderIds: [first, second, cancelled, missing],
      assigneeId: courierA,
    });

    expect(response.status).toBe(200);
    expect(response.body).toEqual({
      assigned: [first, second],
      unchanged: [],
      skipped: [
        { id: cancelled, reason: 'CANCELLED' },
        { id: missing, reason: 'NOT_FOUND' },
      ],
    });
    expect(await orderRow(first)).toMatchObject({ status: 'ASSIGNED', assignee_id: courierA });
    expect(await events(first)).toEqual(['ASSIGNED']);
    expect(await notifications()).toEqual([
      { to: A_PHONE, kind: 'ORDERS_ASSIGNED', title: 'Có 2 đơn mới', status: 'FAKE' },
    ]);
  });

  it('does nothing when the order already belongs to that courier', async () => {
    const [id] = await insertOrders(adminId, [{}]);
    await admin()('POST', '/orders/assign', { orderIds: [id], assigneeId: courierA });
    await notifications();
    await pool.query('DELETE FROM notifications');

    const again = await admin()('POST', '/orders/assign', { orderIds: [id], assigneeId: courierA });

    expect(again.body).toEqual({ assigned: [], unchanged: [id], skipped: [] });
    expect(await events(id)).toEqual(['ASSIGNED']);
    expect(await notifications()).toEqual([]);
  });

  it('reassigns to another courier, resets failed contacts and tells the previous one', async () => {
    const [id] = await insertOrders(adminId, [{}]);
    await admin()('POST', '/orders/assign', { orderIds: [id], assigneeId: courierA });
    await pool.query("UPDATE orders SET status = 'CONTACTED', failed_contact_count = 2 WHERE id = $1", [id]);
    await notifications();
    await pool.query('DELETE FROM notifications');

    const response = await admin()('POST', '/orders/assign', { orderIds: [id], assigneeId: courierB });

    expect(response.body.assigned).toEqual([id]);
    expect(await orderRow(id)).toEqual({ status: 'ASSIGNED', assignee_id: courierB, failed_contact_count: 0 });
    expect(await events(id)).toEqual(['ASSIGNED', 'REASSIGNED']);
    const sent = await notifications();
    expect(sent).toHaveLength(2);
    expect(sent).toEqual(
      expect.arrayContaining([
        // B chưa đăng ký máy nên không gửi được.
        expect.objectContaining({ to: B_PHONE, kind: 'ORDERS_ASSIGNED', status: 'FAILED' }),
        expect.objectContaining({ to: A_PHONE, kind: 'ORDER_UNASSIGNED', status: 'FAKE' }),
      ]),
    );
  });

  it('unassigns back to NEW and tells the courier', async () => {
    const [id, fresh] = await insertOrders(adminId, [{}, {}]);
    await admin()('POST', '/orders/assign', { orderIds: [id], assigneeId: courierA });
    await notifications();
    await pool.query('DELETE FROM notifications');

    const response = await admin()('POST', '/orders/unassign', { orderIds: [id, fresh] });

    expect(response.body).toEqual({ unassigned: [id], skipped: [{ id: fresh, reason: 'NOT_ASSIGNED' }] });
    expect(await orderRow(id)).toEqual({ status: 'NEW', assignee_id: null, failed_contact_count: 0 });
    expect(await events(id)).toEqual(['ASSIGNED', 'UNASSIGNED']);
    expect(await notifications()).toEqual([
      expect.objectContaining({ to: A_PHONE, kind: 'ORDER_UNASSIGNED', status: 'FAKE' }),
    ]);
  });

  it('refuses a locked courier, an admin or a bad body', async () => {
    const [id] = await insertOrders(adminId, [{}]);
    for (const assigneeId of [lockedId, adminId, '00000000-0000-4000-8000-000000000000']) {
      const response = await admin()('POST', '/orders/assign', { orderIds: [id], assigneeId });
      expect(response.status).toBe(400);
      expect(response.body.code).toBe('ASSIGNEE_INVALID');
    }
    expect((await admin()('POST', '/orders/assign', { orderIds: [], assigneeId: courierA })).status).toBe(400);
    expect((await admin()('POST', '/orders/assign', { orderIds: ['x'], assigneeId: courierA })).status).toBe(400);
    expect((await orderRow(id)).status).toBe('NEW');
    expect(await notifications()).toEqual([]);
  });

  it('lists active couriers with how many orders they hold on the given days', async () => {
    const [d12a, d12b, d13] = await insertOrders(adminId, [
      { date: '2026-11-12' },
      { date: '2026-11-12' },
      { date: '2026-11-13' },
    ]);
    await admin()('POST', '/orders/assign', { orderIds: [d12a, d12b, d13], assigneeId: courierA });

    const response = await admin()('GET', '/orders/assignees?dates=2026-11-12');

    expect(response.status).toBe(200);
    expect(response.body).toEqual([
      // Không hỏi kèm đơn thì không có nhãn lịch (specs/014 US3).
      { id: courierA, fullName: 'Người Mẫu', phone: A_PHONE, orderCount: 2, schedule: null },
      { id: courierB, fullName: 'Người Mẫu', phone: B_PHONE, orderCount: 0, schedule: null },
    ]);
    expect((await admin()('GET', '/orders/assignees?dates=12/11/2026')).status).toBe(400);
  });

  it('assigns 200 orders in under a second', async () => {
    await insertManyOrders(adminId, 200);
    const ids = (await pool.query<{ id: string }>('SELECT id FROM orders')).rows.map((row) => row.id);
    // Đo 3 lần (trả đơn về giữa các lần, không tính giờ), lấy lần nhanh nhất để máy bận không làm đỏ test.
    let assigned = 0;
    const ms = await fastestMs(3, async (attempt) => {
      if (attempt > 0) await pool.query("UPDATE orders SET status = 'NEW', assignee_id = NULL");
      const response = await admin()('POST', '/orders/assign', { orderIds: ids, assigneeId: courierA });
      expect(response.status).toBe(200);
      assigned = response.body.assigned.length;
    });
    expect(assigned).toBe(200);
    expect(ms).toBeLessThan(1000);
  });
});
