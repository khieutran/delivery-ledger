import { startServer } from './start-server';
import { clearAuthTestData, clearOrderTestData, createAuthUser, loginToken } from './support/api';
import { testPool } from './support/db';
import { insertOrders } from './support/orders';

const pool = testPool();
const RUN = '3c0ffee0-0000-4000-8000-000000000001';
const BYTES = Buffer.concat([Buffer.from([0xff, 0xd8, 0xff, 0xdb]), Buffer.alloc(64, 7), Buffer.from([0xff, 0xd9])]);

describe('arrival photos', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let tokens: Record<'admin' | 'a' | 'b', string>;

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
    const adminId = await createAuthUser({ phone: '0900000751', role: 'ADMIN' });
    const courierA = await createAuthUser({ phone: '0900000752', role: 'COURIER' });
    await createAuthUser({ phone: '0900000753', role: 'COURIER' });
    tokens = {
      admin: await loginToken(server.url, '0900000751', 'ADMIN_WEB'),
      a: await loginToken(server.url, '0900000752', 'COURIER_APP'),
      b: await loginToken(server.url, '0900000753', 'COURIER_APP'),
    };
    const [id] = await insertOrders(adminId, [{}]);
    await pool.query("UPDATE orders SET status = 'CONTACTED', assignee_id = $2, assigned_at = now() WHERE id = $1", [
      id,
      courierA,
    ]);
    const start = await fetch(`${server.url}/me/runs`, {
      method: 'POST',
      headers: { authorization: `Bearer ${tokens.a}`, 'content-type': 'application/json' },
      body: JSON.stringify({ id: RUN, orderId: id, startedAt: new Date().toISOString() }),
    });
    expect(start.status).toBe(201);
  });

  const photo = (who: keyof typeof tokens, run = RUN) =>
    fetch(`${server.url}/runs/${run}/photo`, { headers: { authorization: `Bearer ${tokens[who]}` } });
  const arrive = () =>
    fetch(`${server.url}/me/runs/${RUN}/arrive`, {
      method: 'POST',
      headers: { authorization: `Bearer ${tokens.a}`, 'content-type': 'application/json' },
      body: JSON.stringify({
        arrivedAt: new Date().toISOString(),
        gpsMeters: 1000,
        gpsState: 'OK',
        editedMeters: null,
        photo: { data: BYTES.toString('base64'), takenAt: new Date().toISOString() },
      }),
    });

  it('has no photo before arriving', async () => {
    expect((await photo('admin')).status).toBe(404);
  });

  it('serves the photo to the manager and to the courier of the run only', async () => {
    expect((await arrive()).status).toBe(200);
    for (const who of ['admin', 'a'] as const) {
      const response = await photo(who);
      expect(response.status).toBe(200);
      expect(response.headers.get('content-type')).toBe('image/jpeg');
      expect(response.headers.get('cache-control')).toBe('private, max-age=86400');
      expect(Buffer.from(await response.arrayBuffer()).equals(BYTES)).toBe(true);
    }
    expect((await photo('b')).status).toBe(404);
    expect((await photo('admin', 'khong-phai-id')).status).toBe(404);
  });
});
