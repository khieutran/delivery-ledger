import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, loginToken } from './support/api';
import { JPEG, photoBody } from './support/completion';
import { testPool } from './support/db';
import { insertOrders } from './support/orders';

const pool = testPool();

describe('report photos before completing an order (Phase 6)', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let tokens: Record<'admin' | 'a' | 'b', string>;
  let orderId = '';
  const call = (who: keyof typeof tokens) => apiCaller(server.url, () => tokens[who]);
  const upload = (who: keyof typeof tokens, body: Record<string, unknown>, id = orderId) =>
    call(who)('POST', `/me/orders/${id}/photos`, body);
  const download = (who: keyof typeof tokens, photoId: string) =>
    fetch(`${server.url}/completion-photos/${photoId}`, { headers: { authorization: `Bearer ${tokens[who]}` } });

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
    const adminId = await createAuthUser({ phone: '0900000661', role: 'ADMIN' });
    const courierA = await createAuthUser({ phone: '0900000662', role: 'COURIER' });
    await createAuthUser({ phone: '0900000663', role: 'COURIER' });
    tokens = {
      admin: await loginToken(server.url, '0900000661', 'ADMIN_WEB'),
      a: await loginToken(server.url, '0900000662', 'COURIER_APP'),
      b: await loginToken(server.url, '0900000663', 'COURIER_APP'),
    };
    [orderId] = await insertOrders(adminId, [{}]);
    await pool.query("UPDATE orders SET status = 'ARRIVED', assignee_id = $2, assigned_at = now() WHERE id = $1", [
      orderId,
      courierA,
    ]);
  });

  it('stores a photo once, even when the app sends it again', async () => {
    const body = photoBody('BEFORE');
    const first = await upload('a', body);
    expect(first.status).toBe(201);
    expect(first.body).toEqual({ id: body.id, kind: 'BEFORE', takenAt: body.takenAt });
    const again = await upload('a', body);
    expect(again.status).toBe(200);
    const rows = await pool.query('SELECT kind, lat, completion_id FROM completion_photos WHERE order_id = $1', [orderId]);
    expect(rows.rows).toEqual([{ kind: 'BEFORE', lat: 10.77, completion_id: null }]);
  });

  it('rejects a photo that is too large, not a JPEG, or of an unknown kind', async () => {
    const big = Buffer.concat([Buffer.from([0xff, 0xd8, 0xff]), Buffer.alloc(1_500_001), Buffer.from([0xff, 0xd9])]);
    expect((await upload('a', photoBody('BEFORE', undefined, big))).status).toBe(400);
    expect((await upload('a', photoBody('BEFORE', undefined, Buffer.from('not a jpeg')))).status).toBe(400);
    expect((await upload('a', photoBody('SELFIE'))).status).toBe(400);
    expect((await upload('a', { ...photoBody('BEFORE'), id: 'x' })).status).toBe(400);
  });

  it('only takes photos for my order once it has arrived', async () => {
    expect((await upload('b', photoBody('BEFORE'))).status).toBe(404);
    await pool.query("UPDATE orders SET status = 'ON_THE_WAY' WHERE id = $1", [orderId]);
    const early = await upload('a', photoBody('BEFORE'));
    expect(early.status).toBe(409);
    expect(early.body.code).toBe('ORDER_NOT_ARRIVED');
  });

  it('serves the photo to the manager and to the courier holding the order only', async () => {
    const body = photoBody('OVERVIEW');
    await upload('a', body);
    const forAdmin = await download('admin', body.id);
    expect(forAdmin.status).toBe(200);
    expect(forAdmin.headers.get('content-type')).toBe('image/jpeg');
    expect(Buffer.from(await forAdmin.arrayBuffer()).equals(JPEG)).toBe(true);
    expect((await download('a', body.id)).status).toBe(200);
    expect((await download('b', body.id)).status).toBe(404);
    expect((await download('admin', '9c0ffee0-0000-4000-8000-000000000001')).status).toBe(404);
  });
});
