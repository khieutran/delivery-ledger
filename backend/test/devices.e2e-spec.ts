import { Pool } from 'pg';
import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, createAuthUser, loginToken } from './support/api';

const pool = new Pool({ connectionString: process.env.TEST_DATABASE_URL });
const ADMIN_PHONE = '0900000951';
const COURIER_PHONE = '0900000952';
const OTHER_PHONE = '0900000953';

async function devices(): Promise<{ token: string; owner: string; platform: string }[]> {
  const result = await pool.query<{ token: string; owner: string; platform: string }>(
    `SELECT d.token, u.phone AS owner, d.platform FROM devices d JOIN users u ON u.id = d.user_id ORDER BY d.token`,
  );
  return result.rows;
}

describe('push device registration', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let courierId = '';

  beforeAll(async () => {
    server = await startServer();
  });
  afterAll(async () => {
    await server?.stop();
    await pool.end();
  });
  beforeEach(async () => {
    await clearAuthTestData();
    await createAuthUser({ phone: ADMIN_PHONE, role: 'ADMIN' });
    courierId = await createAuthUser({ phone: COURIER_PHONE, role: 'COURIER' });
    await createAuthUser({ phone: OTHER_PHONE, role: 'COURIER' });
  });

  async function courier(phone = COURIER_PHONE) {
    const token = await loginToken(server.url, phone, 'COURIER_APP');
    return { token, call: apiCaller(server.url, () => token) };
  }

  it('registers a token for the current session and removes it on request', async () => {
    const { call } = await courier();
    expect((await call('POST', '/me/devices', { token: 'fcm-1', platform: 'ANDROID' })).status).toBe(204);
    expect((await call('POST', '/me/devices', { token: 'fcm-1', platform: 'ANDROID' })).status).toBe(204);
    expect(await devices()).toEqual([{ token: 'fcm-1', owner: COURIER_PHONE, platform: 'ANDROID' }]);
    expect((await call('DELETE', '/me/devices/fcm-1')).status).toBe(204);
    expect((await call('DELETE', '/me/devices/fcm-1')).status).toBe(204);
    expect(await devices()).toEqual([]);
  });

  it('rejects a bad body', async () => {
    const { call } = await courier();
    expect((await call('POST', '/me/devices', { token: '', platform: 'ANDROID' })).status).toBe(400);
    expect((await call('POST', '/me/devices', { token: 'fcm-2', platform: 'WEB' })).status).toBe(400);
  });

  it('moves a token to whoever registers it last on that phone', async () => {
    await (await courier()).call('POST', '/me/devices', { token: 'shared', platform: 'ANDROID' });
    await (await courier(OTHER_PHONE)).call('POST', '/me/devices', { token: 'shared', platform: 'ANDROID' });
    expect(await devices()).toEqual([{ token: 'shared', owner: OTHER_PHONE, platform: 'ANDROID' }]);
  });

  it('does not let one courier remove another courier token', async () => {
    await (await courier()).call('POST', '/me/devices', { token: 'mine', platform: 'ANDROID' });
    expect((await (await courier(OTHER_PHONE)).call('DELETE', '/me/devices/mine')).status).toBe(204);
    expect(await devices()).toHaveLength(1);
  });

  it('drops the device when the session ends by logout, lock or password reset', async () => {
    const first = await courier();
    await first.call('POST', '/me/devices', { token: 'logout', platform: 'ANDROID' });
    expect((await first.call('POST', '/auth/logout')).status).toBe(204);
    expect(await devices()).toEqual([]);

    const admin = apiCaller(server.url, () => adminToken);
    const adminToken = await loginToken(server.url, ADMIN_PHONE, 'ADMIN_WEB');

    await (await courier()).call('POST', '/me/devices', { token: 'lock', platform: 'ANDROID' });
    expect((await admin('POST', `/staff/${courierId}/lock`)).status).toBe(204);
    expect(await devices()).toEqual([]);
    await admin('POST', `/staff/${courierId}/unlock`);

    await (await courier()).call('POST', '/me/devices', { token: 'reset', platform: 'IOS' });
    expect((await admin('POST', `/staff/${courierId}/reset-password`)).status).toBe(200);
    expect(await devices()).toEqual([]);
  });
});
