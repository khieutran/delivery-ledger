import { existsSync, readdirSync } from 'node:fs';
import { join } from 'node:path';
import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, loginToken } from './support/api';
import { testPool } from './support/db';
import { insertOrders } from './support/orders';
import { giveFullSchedule } from './support/schedules';

const pool = testPool();
const ADMIN_PHONE = '0900000721';
const A_PHONE = '0900000722';
const B_PHONE = '0900000723';

const RUN_1 = '1c0ffee0-0000-4000-8000-000000000001';
const RUN_2 = '1c0ffee0-0000-4000-8000-000000000002';

/** JPEG nhỏ nhất đủ đầu và đuôi để máy chủ nhận là ảnh. */
function jpeg(bytes = 200): string {
  return Buffer.concat([Buffer.from([0xff, 0xd8, 0xff, 0xdb]), Buffer.alloc(bytes), Buffer.from([0xff, 0xd9])]).toString(
    'base64',
  );
}

/** Ngày mai theo giờ Việt Nam, để đơn nằm trong danh sách mặc định của nhân viên. */
const TOMORROW = new Date(Date.now() + 7 * 3600_000 + 86400_000).toISOString().slice(0, 10);

// Mốc xuất phát sau giờ thật: lịch sử xếp theo giờ ghi, lúc chia đơn là giờ thật nên xuất phát phải muộn hơn.
const BASE = Math.ceil(Date.now() / 60_000) * 60_000 + 60_000;
const at = (minute: number) => new Date(BASE + minute * 60_000).toISOString();

function arrival(overrides: Record<string, unknown> = {}) {
  return {
    arrivedAt: at(20),
    gpsMeters: 3400,
    gpsState: 'OK',
    editedMeters: null,
    photo: { data: jpeg(), takenAt: at(20), lat: 10.7769, lng: 106.7009, accuracy: 8 },
    ...overrides,
  };
}

describe('delivery runs', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let adminToken = '';
  let aToken = '';
  let bToken = '';
  let adminId = '';
  let courierA = '';
  const admin = () => apiCaller(server.url, () => adminToken);
  const a = () => apiCaller(server.url, () => aToken);
  const b = () => apiCaller(server.url, () => bToken);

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
    await giveFullSchedule(await createAuthUser({ phone: B_PHONE, role: 'COURIER' }));
    adminToken = await loginToken(server.url, ADMIN_PHONE, 'ADMIN_WEB');
    aToken = await loginToken(server.url, A_PHONE, 'COURIER_APP');
    bToken = await loginToken(server.url, B_PHONE, 'COURIER_APP');
  });

  /** [count] đơn Đã liên hệ của nhân viên A. */
  async function agreed(count = 1): Promise<string[]> {
    const ids = await insertOrders(adminId, Array.from({ length: count }, (_, index) => ({ name: `khách ${index + 1}`, date: TOMORROW })));
    expect((await admin()('POST', '/orders/assign', { orderIds: ids, assigneeId: courierA })).status).toBe(200);
    await pool.query("UPDATE orders SET status = 'CONTACTED' WHERE id = ANY($1)", [ids]);
    return ids;
  }
  const status = async (id: string) =>
    (await pool.query<{ status: string }>('SELECT status FROM orders WHERE id = $1', [id])).rows[0].status;
  const events = async (id: string) =>
    ((await admin()('GET', `/orders/${id}`)).body.events as { type: string }[]).map((event) => event.type);

  it('starts a run once, even when the app sends it again', async () => {
    const [id] = await agreed();
    const first = await a()('POST', '/me/runs', { id: RUN_1, orderId: id, startedAt: at(0) });
    expect(first.status).toBe(201);
    expect(first.body).toMatchObject({
      id: RUN_1,
      orderId: id,
      startedAt: at(0),
      arrivedAt: null,
      cancelledAt: null,
      gpsMeters: null,
      editedMeters: null,
      hasPhoto: false,
    });
    expect(await status(id)).toBe('ON_THE_WAY');
    const again = await a()('POST', '/me/runs', { id: RUN_1, orderId: id, startedAt: at(0) });
    expect(again.status).toBe(200);
    expect(again.body.id).toBe(RUN_1);
    expect((await events(id))[0]).toBe('RUN_STARTED');

    const mine = (await a()('GET', '/me/orders')).body.items.find((item: { id: string }) => item.id === id);
    expect(mine).toMatchObject({ status: 'ON_THE_WAY', run: { id: RUN_1, arrivedAt: null } });
  });

  it('refuses a second open run, an order not agreed yet, and an order of someone else', async () => {
    const [first, second] = await agreed(2);
    await a()('POST', '/me/runs', { id: RUN_1, orderId: first, startedAt: at(0) });
    const busy = await a()('POST', '/me/runs', { id: RUN_2, orderId: second, startedAt: at(1) });
    expect(busy.status).toBe(409);
    expect(busy.body.code).toBe('RUN_ACTIVE');

    const [waiting] = await insertOrders(adminId, [{}]);
    await admin()('POST', '/orders/assign', { orderIds: [waiting], assigneeId: courierA });
    await a()('POST', `/me/runs/${RUN_1}/cancel`, {});
    const notReady = await a()('POST', '/me/runs', { id: RUN_2, orderId: waiting, startedAt: at(2) });
    expect(notReady.status).toBe(409);
    expect(notReady.body.code).toBe('ORDER_NOT_READY');

    expect((await b()('POST', '/me/runs', { id: RUN_2, orderId: second, startedAt: at(2) })).status).toBe(404);
  });

  it('stores points once per sequence number, also after the run closed, only from its owner', async () => {
    const [id] = await agreed();
    await a()('POST', '/me/runs', { id: RUN_1, orderId: id, startedAt: at(0) });
    const point = (seq: number) => ({ seq, lat: 10.77 + seq / 1000, lng: 106.7, accuracy: 6, recordedAt: at(seq) });
    expect((await a()('POST', `/me/runs/${RUN_1}/points`, { points: [point(1), point(2)] })).status).toBe(204);
    expect((await a()('POST', `/me/runs/${RUN_1}/points`, { points: [point(2), point(3)] })).status).toBe(204);
    await a()('POST', `/me/runs/${RUN_1}/arrive`, arrival());
    expect((await a()('POST', `/me/runs/${RUN_1}/points`, { points: [point(4)] })).status).toBe(204);
    const stored = await pool.query<{ seq: number }>('SELECT seq FROM run_points WHERE run_id = $1 ORDER BY seq', [RUN_1]);
    expect(stored.rows.map((row) => row.seq)).toEqual([1, 2, 3, 4]);

    expect((await b()('POST', `/me/runs/${RUN_1}/points`, { points: [point(5)] })).status).toBe(404);
    expect((await a()('POST', `/me/runs/${RUN_1}/points`, { points: [{ ...point(6), lat: 91 }] })).status).toBe(400);
  });

  it('arrives with one photo and the distance, once, and the photo lands on disk', async () => {
    const [id] = await agreed();
    await a()('POST', '/me/runs', { id: RUN_1, orderId: id, startedAt: at(0) });
    const filesBefore = readdirSync(server.uploadDir).length;
    const arrived = await a()('POST', `/me/runs/${RUN_1}/arrive`, arrival({ editedMeters: 3600 }));
    expect(arrived.status).toBe(200);
    expect(arrived.body).toMatchObject({
      arrivedAt: at(20),
      gpsMeters: 3400,
      editedMeters: 3600,
      gpsState: 'OK',
      hasPhoto: true,
      photoTakenAt: at(20),
      photoLat: 10.7769,
      photoLng: 106.7009,
    });
    expect(await status(id)).toBe('ARRIVED');
    expect(await events(id)).toEqual(expect.arrayContaining(['ARRIVED', 'RUN_STARTED']));

    const again = await a()('POST', `/me/runs/${RUN_1}/arrive`, arrival({ gpsMeters: 9999 }));
    expect(again.status).toBe(200);
    expect(again.body.gpsMeters).toBe(3400);
    expect(readdirSync(server.uploadDir)).toHaveLength(filesBefore + 1);
    const file = (await pool.query<{ file_name: string }>('SELECT file_name FROM run_photos WHERE run_id = $1', [RUN_1]))
      .rows[0].file_name;
    expect(existsSync(join(server.uploadDir, file))).toBe(true);
  });

  it('accepts a photo just under 1,5 MB', async () => {
    const [id] = await agreed();
    await a()('POST', '/me/runs', { id: RUN_1, orderId: id, startedAt: at(0) });
    const response = await a()('POST', `/me/runs/${RUN_1}/arrive`, arrival({ photo: { data: jpeg(1_499_000), takenAt: at(20) } }));
    expect(response.status).toBe(200);
  });

  it('refuses a broken or oversized photo and bad distances', async () => {
    const [id] = await agreed();
    await a()('POST', '/me/runs', { id: RUN_1, orderId: id, startedAt: at(0) });
    for (const body of [
      arrival({ photo: { data: Buffer.from('không phải ảnh').toString('base64'), takenAt: at(20) } }),
      arrival({ photo: { data: jpeg(1_600_000), takenAt: at(20) } }),
      arrival({ photo: undefined }),
      arrival({ gpsMeters: -1 }),
      arrival({ editedMeters: 500_001 }),
      arrival({ gpsState: 'MAYBE' }),
      arrival({ gpsMeters: null, gpsState: 'NONE', editedMeters: null }),
    ]) {
      expect((await a()('POST', `/me/runs/${RUN_1}/arrive`, body)).status).toBe(400);
    }
    expect(await status(id)).toBe('ON_THE_WAY');
  });

  it('cancels a started run back to agreed, once; an arrived run cannot be cancelled', async () => {
    const [first, second] = await agreed(2);
    await a()('POST', '/me/runs', { id: RUN_1, orderId: first, startedAt: at(0) });
    const cancelled = await a()('POST', `/me/runs/${RUN_1}/cancel`, {});
    expect(cancelled.status).toBe(200);
    expect(cancelled.body).toMatchObject({ cancelReason: 'COURIER', cancelledAt: expect.any(String) });
    expect(await status(first)).toBe('CONTACTED');
    expect((await a()('POST', `/me/runs/${RUN_1}/cancel`, {})).status).toBe(200);
    expect(await events(first)).toEqual(expect.arrayContaining(['RUN_CANCELLED']));
    const closed = await a()('POST', `/me/runs/${RUN_1}/arrive`, arrival());
    expect(closed.status).toBe(409);
    expect(closed.body.code).toBe('RUN_CLOSED');

    await a()('POST', '/me/runs', { id: RUN_2, orderId: second, startedAt: at(5) });
    await a()('POST', `/me/runs/${RUN_2}/arrive`, arrival());
    expect((await a()('POST', `/me/runs/${RUN_2}/cancel`, {})).status).toBe(409);
  });

  it('does not let the courier reject an order on the way or arrived', async () => {
    const [id] = await agreed();
    await a()('POST', '/me/runs', { id: RUN_1, orderId: id, startedAt: at(0) });
    const refused = await a()('POST', `/me/orders/${id}/reject`, { reason: 'Không kịp giờ' });
    expect(refused.status).toBe(409);
    expect(refused.body.code).toBe('ORDER_RUNNING');
  });

  describe('editing the distance', () => {
    async function arrived(): Promise<string> {
      const [id] = await agreed();
      await a()('POST', '/me/runs', { id: RUN_1, orderId: id, startedAt: new Date().toISOString() });
      await a()('POST', `/me/runs/${RUN_1}/arrive`, arrival({ arrivedAt: new Date().toISOString() }));
      return id;
    }

    it('keeps the GPS distance and the courier edit apart, on the day of arrival', async () => {
      const id = await arrived();
      const edited = await a()('PATCH', `/me/runs/${RUN_1}/km`, { editedMeters: 3900 });
      expect(edited.status).toBe(200);
      expect(edited.body).toMatchObject({ gpsMeters: 3400, editedMeters: 3900 });
      expect(await events(id)).toEqual(expect.arrayContaining(['KM_EDITED']));
    });

    it('locks the courier edit after the day of arrival', async () => {
      await arrived();
      await pool.query("UPDATE runs SET arrived_at = now() - interval '2 days' WHERE id = $1", [RUN_1]);
      const locked = await a()('PATCH', `/me/runs/${RUN_1}/km`, { editedMeters: 3900 });
      expect(locked.status).toBe(409);
      expect(locked.body.code).toBe('KM_LOCKED');
    });

    it('lets the manager edit any time with a reason, and records who did it', async () => {
      const id = await arrived();
      await pool.query("UPDATE runs SET arrived_at = now() - interval '2 days' WHERE id = $1", [RUN_1]);
      expect((await admin()('PATCH', `/runs/${RUN_1}/km`, { editedMeters: 4100 })).status).toBe(400);
      const edited = await admin()('PATCH', `/runs/${RUN_1}/km`, { editedMeters: 4100, reason: 'Theo sổ km xe' });
      expect(edited.status).toBe(200);
      expect(edited.body).toMatchObject({ gpsMeters: 3400, editedMeters: 4100, editReason: 'Theo sổ km xe' });
      const row = (await pool.query<{ edited_by_id: string }>('SELECT edited_by_id FROM runs WHERE id = $1', [RUN_1]))
        .rows[0];
      expect(row.edited_by_id).toBe(adminId);
      expect(await events(id)).toEqual(expect.arrayContaining(['KM_EDITED']));
    });

    it('refuses bad distances, runs not arrived yet and runs of someone else', async () => {
      await arrived();
      for (const body of [{ editedMeters: -1 }, { editedMeters: 500_001 }, { editedMeters: 1.5 }, {}]) {
        expect((await a()('PATCH', `/me/runs/${RUN_1}/km`, body)).status).toBe(400);
      }
      expect((await b()('PATCH', `/me/runs/${RUN_1}/km`, { editedMeters: 100 })).status).toBe(404);
      const [other] = await agreed();
      await a()('POST', '/me/runs', { id: RUN_2, orderId: other, startedAt: at(0) });
      expect((await a()('PATCH', `/me/runs/${RUN_2}/km`, { editedMeters: 100 })).status).toBe(409);
    });
  });

  it('rejects bad input', async () => {
    const [id] = await agreed();
    for (const body of [
      { id: 'x', orderId: id, startedAt: at(0) },
      { id: RUN_1, orderId: id, startedAt: 'hôm qua' },
      { id: RUN_1, startedAt: at(0) },
    ]) {
      expect((await a()('POST', '/me/runs', body)).status).toBe(400);
    }
    expect((await a()('POST', '/me/runs/khong-phai-id/cancel', {})).status).toBe(404);
  });
});
