import { Pool } from 'pg';
import { startServer } from './start-server';
import { clearAuthTestData, createAuthUser, loginToken, type ClientApp } from './support/api';

const pool = new Pool({ connectionString: process.env.TEST_DATABASE_URL });

describe('sessions over HTTP', () => {
  let server: Awaited<ReturnType<typeof startServer>>;

  beforeAll(async () => { server = await startServer(); });
  afterAll(async () => { await server?.stop(); await pool.end(); });
  beforeEach(async () => clearAuthTestData());

  const me = (token: string) =>
    fetch(`${server.url}/me`, { headers: { authorization: `Bearer ${token}` } });

  it('makes a token unusable after logout', async () => {
    await createAuthUser({ phone: '0900000301', role: 'COURIER' });
    const token = await loginToken(server.url, '0900000301', 'COURIER_APP');
    expect((await me(token)).status).toBe(200);

    const logout = await fetch(`${server.url}/auth/logout`, {
      method: 'POST',
      headers: { authorization: `Bearer ${token}` },
    });
    expect(logout.status).toBe(204);
    expect((await me(token)).status).toBe(401);
  });

  it('requires a session to log out', async () => {
    const response = await fetch(`${server.url}/auth/logout`, { method: 'POST' });
    expect(response.status).toBe(401);
    expect(await response.json()).toMatchObject({ code: 'UNAUTHENTICATED' });
  });

  it.each([
    ['ADMIN', 'ADMIN_WEB', '0900000302', '12 hours 1 minute'],
    ['COURIER', 'COURIER_APP', '0900000303', '30 days 1 minute'],
  ] as const)('expires an idle %s session', async (role, app: ClientApp, phone, idle) => {
    await createAuthUser({ phone, role });
    const token = await loginToken(server.url, phone, app);
    await pool.query(`UPDATE sessions SET last_used_at = now() - interval '${idle}'`);
    expect((await me(token)).status).toBe(401);
  });

  it('extends an active session', async () => {
    await createAuthUser({ phone: '0900000304', role: 'ADMIN' });
    const token = await loginToken(server.url, '0900000304', 'ADMIN_WEB');
    await pool.query(`UPDATE sessions SET last_used_at = now() - interval '11 hours'`);
    expect((await me(token)).status).toBe(200);
    await pool.query(`UPDATE sessions SET last_used_at = last_used_at - interval '11 hours'`);
    expect((await me(token)).status).toBe(200);
  });

  it('rejects a session of a user locked afterwards', async () => {
    await createAuthUser({ phone: '0900000305', role: 'COURIER' });
    const token = await loginToken(server.url, '0900000305', 'COURIER_APP');
    await pool.query('UPDATE users SET is_active = false');
    expect((await me(token)).status).toBe(401);
  });
});
