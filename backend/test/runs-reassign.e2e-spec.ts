import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, loginToken } from './support/api';
import { testPool } from './support/db';
import { insertOrders } from './support/orders';
import { giveFullSchedule } from './support/schedules';

const pool = testPool();
const ADMIN_PHONE = '0900000731';
const A_PHONE = '0900000732';
const B_PHONE = '0900000733';
const RUN_1 = '2c0ffee0-0000-4000-8000-000000000001';

const at = (minute: number) => new Date(Date.UTC(2026, 10, 11, 2, minute)).toISOString();
const jpeg = () =>
  Buffer.concat([Buffer.from([0xff, 0xd8, 0xff, 0xdb]), Buffer.alloc(50), Buffer.from([0xff, 0xd9])]).toString('base64');

describe('runs when the manager takes an order back', () => {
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
    await server?.stop();
    try {
      await clearOrderTestData();
    } finally {
      await pool.end();
    }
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

  /** Một đơn của A đang chạy, đã ghi hai điểm. */
  async function running(): Promise<string> {
    const [id] = await insertOrders(adminId, [{}]);
    await admin()('POST', '/orders/assign', { orderIds: [id], assigneeId: courierA });
    await pool.query("UPDATE orders SET status = 'CONTACTED' WHERE id = $1", [id]);
    expect((await a()('POST', '/me/runs', { id: RUN_1, orderId: id, startedAt: at(0) })).status).toBe(201);
    const point = (seq: number) => ({ seq, lat: 10.77, lng: 106.7 + seq / 1000, accuracy: 5, recordedAt: at(seq) });
    await a()('POST', `/me/runs/${RUN_1}/points`, { points: [point(1), point(2)] });
    return id;
  }
  const run = async () =>
    (
      await pool.query<{ cancel_reason: string | null; cancelled_at: Date | null }>(
        'SELECT cancel_reason, cancelled_at FROM runs WHERE id = $1',
        [RUN_1],
      )
    ).rows[0];
  const points = async () => (await pool.query('SELECT 1 FROM run_points WHERE run_id = $1', [RUN_1])).rowCount;

  it.each([
    ['REASSIGNED', (id: string) => ({ path: '/orders/assign', body: { orderIds: [id], assigneeId: '' } })],
    ['UNASSIGNED', (id: string) => ({ path: '/orders/unassign', body: { orderIds: [id] } })],
    ['ORDER_CANCELLED', (id: string) => ({ path: `/orders/${id}/cancel`, body: undefined })],
  ])('closes the open run with %s and keeps the recorded points', async (reason, request) => {
    const id = await running();
    const { path, body } = request(id);
    const payload = body && 'assigneeId' in body ? { ...body, assigneeId: courierB } : body;
    const response = await admin()('POST', path, payload);
    expect(response.status).toBe(200);
    expect(await run()).toMatchObject({ cancel_reason: reason, cancelled_at: expect.any(Date) });
    expect(await points()).toBe(2);

    // Máy nhân viên còn gửi bù điểm sau khi mất mạng: vẫn nhận.
    const late = { seq: 3, lat: 10.77, lng: 106.71, accuracy: 5, recordedAt: at(3) };
    expect((await a()('POST', `/me/runs/${RUN_1}/points`, { points: [late] })).status).toBe(204);
    expect(await points()).toBe(3);
    // Tới nơi một lượt đã bị đóng thì báo rõ.
    const arrive = await a()('POST', `/me/runs/${RUN_1}/arrive`, {
      arrivedAt: at(10),
      gpsMeters: 100,
      gpsState: 'OK',
      editedMeters: null,
      photo: { data: jpeg(), takenAt: at(10) },
    });
    expect(arrive.status).toBe(409);
  });

  it('does not move an arrived order to someone else, but lets the manager cancel it', async () => {
    const id = await running();
    await a()('POST', `/me/runs/${RUN_1}/arrive`, {
      arrivedAt: at(10),
      gpsMeters: 100,
      gpsState: 'OK',
      editedMeters: null,
      photo: { data: jpeg(), takenAt: at(10) },
    });
    const moved = await admin()('POST', '/orders/assign', { orderIds: [id], assigneeId: courierB });
    expect(moved.body).toMatchObject({ assigned: [], skipped: [{ id, reason: 'ARRIVED' }] });
    const dropped = await admin()('POST', '/orders/unassign', { orderIds: [id] });
    expect(dropped.body).toMatchObject({ unassigned: [], skipped: [{ id, reason: 'ARRIVED' }] });
    expect((await admin()('POST', `/orders/${id}/cancel`)).body.status).toBe('CANCELLED');
    expect((await run()).cancel_reason).toBeNull();
  });
});
