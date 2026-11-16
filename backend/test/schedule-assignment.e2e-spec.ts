import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, loginToken } from './support/api';
import { testPool } from './support/db';
import { insertOrders } from './support/orders';
import { setDay } from './support/schedules';

// Chặn chia đơn theo lịch làm việc (specs/014 US3, contracts/api.md "Chia đơn (sửa)").
const DAY = '2026-11-18';

describe('assignment follows the work schedule (specs/014 US3)', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let adminToken = '';
  let adminId = '';
  let anId = '';
  let binhId = '';
  let admin: ReturnType<typeof apiCaller>;
  const pool = testPool();

  const order = async (time: string | null, date = DAY) => (await insertOrders(adminId, [{ date, time }]))[0];
  const codeOf = async (id: string) => {
    const row = await pool.query<{ number: number }>('SELECT number FROM orders WHERE id = $1', [id]);
    return `DH${String(row.rows[0].number).padStart(6, '0')}`;
  };
  const holder = async (id: string) =>
    (await pool.query<{ assignee_id: string | null }>('SELECT assignee_id FROM orders WHERE id = $1', [id])).rows[0]
      .assignee_id;

  beforeAll(async () => {
    server = await startServer();
    admin = apiCaller(server.url, () => adminToken);
  });
  afterAll(async () => {
    await clearOrderTestData();
    await pool.end();
    await server?.stop();
  });
  beforeEach(async () => {
    await clearOrderTestData();
    await clearAuthTestData();
    adminId = await createAuthUser({
      phone: '0900000981',
      role: 'ADMIN',
      fullName: 'Quản Lý Thử',
    });
    anId = await createAuthUser({
      phone: '0900000982',
      role: 'COURIER',
      fullName: 'Nhân Viên An',
    });
    binhId = await createAuthUser({
      phone: '0900000983',
      role: 'COURIER',
      fullName: 'Nhân Viên Bình',
    });
    adminToken = await loginToken(server.url, '0900000981', 'ADMIN_WEB');
  });

  it('rejects the whole batch when one order falls in a shift the courier did not register', async () => {
    await setDay(anId, DAY, true, false);
    const morning = await order('08:30');
    const afternoon = await order('15:00');
    const response = await admin('POST', '/orders/assign', {
      orderIds: [morning, afternoon],
      assigneeId: anId,
    });
    expect(response.status).toBe(409);
    expect(response.body).toMatchObject({
      code: 'SCHEDULE_CONFLICT',
      conflicts: [
        {
          orderId: afternoon,
          code: await codeOf(afternoon),
          date: DAY,
          shift: 'AFTERNOON',
        },
      ],
    });
    expect(response.body.message).toBe(
      `Nhân Viên An không đăng ký ca của 1 đơn: ${await codeOf(afternoon)} (ca chiều 18/11). ` +
        'Sửa lịch ở mục Lịch làm việc trước.',
    );
    expect(await holder(morning)).toBeNull();
    expect(await holder(afternoon)).toBeNull();
  });

  it('rejects a courier who has not sent the schedule for that week, accepts one with the shifts', async () => {
    const id = await order('09:00');
    const unregistered = await admin('POST', '/orders/assign', {
      orderIds: [id],
      assigneeId: anId,
    });
    expect(unregistered.status).toBe(409);
    expect(unregistered.body.conflicts).toEqual([{ orderId: id, code: await codeOf(id), date: DAY, shift: 'MORNING' }]);

    await setDay(anId, DAY, true, false);
    const ok = await admin('POST', '/orders/assign', {
      orderIds: [id],
      assigneeId: anId,
    });
    expect(ok.status).toBe(200);
    expect(ok.body.assigned).toEqual([id]);
  });

  it('an order without a time only needs one shift that day', async () => {
    const id = await order(null);
    await setDay(anId, DAY, false, true);
    await setDay(binhId, DAY, false, false);
    expect(
      (
        await admin('POST', '/orders/assign', {
          orderIds: [id],
          assigneeId: binhId,
        })
      ).body,
    ).toMatchObject({
      code: 'SCHEDULE_CONFLICT',
      conflicts: [{ orderId: id, shift: 'DAY' }],
    });
    expect(
      (
        await admin('POST', '/orders/assign', {
          orderIds: [id],
          assigneeId: anId,
        })
      ).status,
    ).toBe(200);
  });

  it('reassigning a held order to someone off that shift is rejected and the order stays', async () => {
    await setDay(anId, DAY, true, true);
    await setDay(binhId, DAY, true, false);
    const id = await order('15:00');
    expect(
      (
        await admin('POST', '/orders/assign', {
          orderIds: [id],
          assigneeId: anId,
        })
      ).status,
    ).toBe(200);
    const moved = await admin('POST', '/orders/assign', {
      orderIds: [id],
      assigneeId: binhId,
    });
    expect(moved.status).toBe(409);
    expect(moved.body.code).toBe('SCHEDULE_CONFLICT');
    expect(await holder(id)).toBe(anId);
  });

  it('PATCH of a held order cannot move it into a shift the holder does not work; a free order moves freely', async () => {
    await setDay(anId, DAY, true, false);
    const held = await order('08:30');
    expect(
      (
        await admin('POST', '/orders/assign', {
          orderIds: [held],
          assigneeId: anId,
        })
      ).status,
    ).toBe(200);

    const late = await admin('PATCH', `/orders/${held}`, {
      ceremonyTime: '15:00',
    });
    expect(late.status).toBe(409);
    expect(late.body).toMatchObject({
      code: 'SCHEDULE_CONFLICT',
      conflicts: [{ orderId: held, date: DAY, shift: 'AFTERNOON' }],
    });
    const otherDay = await admin('PATCH', `/orders/${held}`, {
      ceremonyDate: '2026-11-19',
    });
    expect(otherDay.status).toBe(409);
    expect((await admin('PATCH', `/orders/${held}`, { ceremonyTime: '10:00' })).status).toBe(200);
    expect((await admin('PATCH', `/orders/${held}`, { note: 'Gọi trước' })).status).toBe(200);

    const free = await order('08:30');
    expect((await admin('PATCH', `/orders/${free}`, { ceremonyTime: '15:00' })).status).toBe(200);
  });

  it('GET /orders/assignees labels each courier against the chosen orders', async () => {
    await setDay(anId, DAY, true, true);
    await setDay(binhId, DAY, true, false);
    const morning = await order('08:30');
    const afternoon = await order('15:00');
    await createAuthUser({
      phone: '0900000984',
      role: 'COURIER',
      fullName: 'Nhân Viên Chi',
    });

    const labelled = await admin('GET', `/orders/assignees?dates=${DAY}&orderIds=${morning},${afternoon}`);
    expect(labelled.status).toBe(200);
    const byName = Object.fromEntries(labelled.body.map((row: { fullName: string }) => [row.fullName, row]));
    expect(byName['Nhân Viên An'].schedule).toEqual({
      state: 'OK',
      missing: [],
    });
    expect(byName['Nhân Viên Bình'].schedule).toEqual({
      state: 'MISSING',
      missing: [{ date: DAY, shift: 'AFTERNOON' }],
    });
    expect(byName['Nhân Viên Chi'].schedule).toEqual({
      state: 'UNREGISTERED',
      missing: [
        { date: DAY, shift: 'MORNING' },
        { date: DAY, shift: 'AFTERNOON' },
      ],
    });

    const plain = await admin('GET', `/orders/assignees?dates=${DAY}`);
    expect(plain.body.every((row: { schedule: unknown }) => row.schedule === null)).toBe(true);
  });
});
