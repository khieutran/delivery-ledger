import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, loginToken } from './support/api';
import { insertOrders } from './support/orders';
import { testPool } from './support/db';
import { giveFullSchedule } from './support/schedules';

const pool = testPool();
const ADMIN_PHONE = '0900000971';
const COURIER_PHONE = '0900000972';

async function sent(): Promise<string[]> {
  for (let attempt = 0; attempt < 50; attempt++) {
    const pending = await pool.query("SELECT 1 FROM notifications WHERE status = 'PENDING'");
    if (pending.rowCount === 0) break;
    await new Promise((resolve) => setTimeout(resolve, 50));
  }
  const result = await pool.query<{ kind: string }>('SELECT kind FROM notifications ORDER BY created_at');
  return result.rows.map((row) => row.kind);
}

describe('orders that have been assigned', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let token = '';
  let adminId = '';
  let courierId = '';
  const call = () => apiCaller(server.url, () => token);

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
    courierId = await createAuthUser({ phone: COURIER_PHONE, role: 'COURIER' });
    await giveFullSchedule(courierId);
    token = await loginToken(server.url, ADMIN_PHONE, 'ADMIN_WEB');
  });

  async function assigned(count = 1): Promise<string[]> {
    const ids = await insertOrders(
      adminId,
      Array.from({ length: count }, (_, index) => ({ name: `khách ${index + 1}` })),
    );
    await call()('POST', '/orders/assign', { orderIds: ids, assigneeId: courierId });
    await sent();
    await pool.query('DELETE FROM notifications');
    return ids;
  }

  it('filters by the new statuses and by assignee, and shows who holds each order', async () => {
    const [held, contacted] = await assigned(2);
    await pool.query("UPDATE orders SET status = 'CONTACTED', failed_contact_count = 1 WHERE id = $1", [contacted]);
    const [fresh] = await insertOrders(adminId, [{ name: 'khách mới' }]);
    const ids = (body: { items: { id: string }[] }) => body.items.map((item) => item.id).sort();

    expect(ids((await call()('GET', '/orders?status=ASSIGNED')).body)).toEqual([held]);
    expect(ids((await call()('GET', '/orders?status=CONTACTED')).body)).toEqual([contacted]);
    expect(ids((await call()('GET', `/orders?assignee=${courierId}`)).body)).toEqual([held, contacted].sort());
    expect(ids((await call()('GET', '/orders?assignee=none')).body)).toEqual([fresh]);
    expect((await call()('GET', '/orders?assignee=ai-do')).status).toBe(400);

    const list = (await call()('GET', '/orders')).body.items as Record<string, unknown>[];
    expect(list.find((item) => item.id === contacted)).toMatchObject({
      status: 'CONTACTED',
      assignee: { id: courierId, fullName: 'Người Mẫu' },
      failedContactCount: 1,
    });
    expect(list.find((item) => item.id === fresh)).toMatchObject({ assignee: null, failedContactCount: 0 });
  });

  it('edits an assigned order and tells the courier only when day, time or address changes', async () => {
    const [id] = await assigned();
    const note = await call()('PATCH', `/orders/${id}`, { note: 'Gọi trước 30 phút' });
    expect(note.status).toBe(200);
    expect(note.body.status).toBe('ASSIGNED');
    expect(await sent()).toEqual([]);

    expect((await call()('PATCH', `/orders/${id}`, { ceremonyTime: '15:30' })).status).toBe(200);
    expect((await call()('PATCH', `/orders/${id}`, { address: '99 Đường Mới' })).status).toBe(200);
    expect(await sent()).toEqual(['ORDER_CHANGED', 'ORDER_CHANGED']);

    const detail = (await call()('GET', `/orders/${id}`)).body;
    expect(detail.events.map((event: { type: string }) => event.type)).toEqual([
      'DETAILS_CHANGED',
      'DETAILS_CHANGED',
      'ASSIGNED',
    ]);
  });

  it('cancels an assigned order and tells the courier; a new order is cancelled silently', async () => {
    const [id] = await assigned();
    const [fresh] = await insertOrders(adminId, [{}]);

    expect((await call()('POST', `/orders/${id}/cancel`)).body.status).toBe('CANCELLED');
    expect((await call()('POST', `/orders/${fresh}/cancel`)).body.status).toBe('CANCELLED');
    expect(await sent()).toEqual(['ORDER_CANCELLED']);
    expect((await call()('PATCH', `/orders/${id}`, { note: 'x' })).status).toBe(409);
  });

  it('returns the history newest first with the people involved', async () => {
    const [id] = await assigned();
    const other = await createAuthUser({ phone: '0900000973', role: 'COURIER' });
    await giveFullSchedule(other);
    await call()('POST', '/orders/assign', { orderIds: [id], assigneeId: other });
    await call()('POST', '/orders/unassign', { orderIds: [id] });

    const detail = (await call()('GET', `/orders/${id}`)).body;

    expect(detail.assignee).toBeNull();
    expect(detail.events).toEqual([
      expect.objectContaining({ type: 'UNASSIGNED', actor: { id: adminId, fullName: 'Người Mẫu' }, to: null }),
      expect.objectContaining({
        type: 'REASSIGNED',
        from: { id: courierId, fullName: 'Người Mẫu' },
        to: { id: other, fullName: 'Người Mẫu' },
      }),
      expect.objectContaining({ type: 'ASSIGNED', from: null, to: { id: courierId, fullName: 'Người Mẫu' } }),
    ]);
    expect(detail.events[0]).toEqual({
      id: expect.any(String),
      type: 'UNASSIGNED',
      actor: { id: adminId, fullName: 'Người Mẫu' },
      from: { id: other, fullName: 'Người Mẫu' },
      to: null,
      note: '',
      phone: null,
      recordedAt: expect.any(String),
    });
  });
});
