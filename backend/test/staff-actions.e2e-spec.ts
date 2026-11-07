import { Pool } from 'pg';
import { startServer } from './start-server';
import { clearAuthTestData, createAuthUser, login, loginToken, TEST_PASSWORD } from './support/api';

const pool = new Pool({ connectionString: process.env.TEST_DATABASE_URL });
const ADMIN_PHONE = '0900000811';
const COURIER_PHONE = '0900000812';

describe('staff actions', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let token: string;
  let courierId: string;

  beforeAll(async () => { server = await startServer(); });
  afterAll(async () => { await server?.stop(); await pool.end(); });
  beforeEach(async () => {
    await clearAuthTestData();
    await createAuthUser({ phone: ADMIN_PHONE, role: 'ADMIN' });
    courierId = await createAuthUser({ phone: COURIER_PHONE, role: 'COURIER' });
    token = await loginToken(server.url, ADMIN_PHONE, 'ADMIN_WEB');
  });

  const action = (name: string) =>
    fetch(`${server.url}/staff/${courierId}/${name}`, {
      method: 'POST',
      headers: { authorization: `Bearer ${token}` },
    });
  const me = (sessionToken: string) =>
    fetch(`${server.url}/me`, { headers: { authorization: `Bearer ${sessionToken}` } });
  async function eventCount(type: string): Promise<number> {
    const result = await pool.query('SELECT 1 FROM security_events WHERE type = $1', [type]);
    return result.rowCount ?? 0;
  }

  it('locks a courier: session dies at once and login is refused', async () => {
    const session = await loginToken(server.url, COURIER_PHONE, 'COURIER_APP');
    expect((await action('lock')).status).toBe(204);
    expect((await me(session)).status).toBe(401);
    expect((await login(server.url, COURIER_PHONE, TEST_PASSWORD, 'COURIER_APP')).status).toBe(401);
    expect(await eventCount('ACCOUNT_LOCKED')).toBe(1);
  });

  it('unlocks a courier and clears login failures', async () => {
    await pool.query(
      `UPDATE users SET failed_login_count = 3, locked_until = now() + interval '10 minutes' WHERE id = $1`,
      [courierId],
    );
    await action('lock');
    expect((await action('unlock')).status).toBe(204);
    expect((await login(server.url, COURIER_PHONE, TEST_PASSWORD, 'COURIER_APP')).status).toBe(200);
    expect(await eventCount('ACCOUNT_UNLOCKED')).toBe(1);
  });

  it('keeps the old session dead after unlock', async () => {
    const session = await loginToken(server.url, COURIER_PHONE, 'COURIER_APP');
    await action('lock');
    await action('unlock');
    expect((await me(session)).status).toBe(401);
  });

  it('resets a password: old sessions die, old password fails, temporary password works', async () => {
    const session = await loginToken(server.url, COURIER_PHONE, 'COURIER_APP');
    const response = await action('reset-password');
    expect(response.status).toBe(200);
    const body = (await response.json()) as {
      user: { mustChangePassword: boolean };
      temporaryPassword: string;
    };
    expect(body.user.mustChangePassword).toBe(true);
    expect((await me(session)).status).toBe(401);
    expect((await login(server.url, COURIER_PHONE, TEST_PASSWORD, 'COURIER_APP')).status).toBe(401);
    expect((await login(server.url, COURIER_PHONE, body.temporaryPassword, 'COURIER_APP')).status).toBe(200);
    expect(await eventCount('PASSWORD_RESET')).toBe(1);
  });
});
