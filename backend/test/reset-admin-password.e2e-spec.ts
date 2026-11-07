import { spawnSync } from 'node:child_process';
import { join } from 'node:path';
import { Pool } from 'pg';
import { startServer } from './start-server';
import { clearAuthTestData, createAuthUser, login, loginToken } from './support/api';

const pool = new Pool({ connectionString: process.env.TEST_DATABASE_URL });
const ADMIN_PHONE = '0900000821';

function runCli(phone: string) {
  return spawnSync('node', [join(__dirname, '../dist/cli/reset-admin-password.js'), phone], {
    cwd: join(__dirname, '..'),
    env: { ...process.env, DATABASE_URL: process.env.TEST_DATABASE_URL, APP_ENV: 'production' },
    encoding: 'utf8',
    timeout: 15000,
  });
}

describe('reset-admin-password command', () => {
  let server: Awaited<ReturnType<typeof startServer>>;

  beforeAll(async () => { server = await startServer(); });
  afterAll(async () => { await server?.stop(); await pool.end(); });
  beforeEach(async () => clearAuthTestData());

  it('prints a working temporary password and revokes sessions, also in production', async () => {
    await createAuthUser({ phone: ADMIN_PHONE, role: 'ADMIN' });
    const session = await loginToken(server.url, ADMIN_PHONE, 'ADMIN_WEB');

    const run = runCli(ADMIN_PHONE);
    expect(run.status).toBe(0);
    const password = run.stdout.trim().split(/\s+/).pop() as string;
    expect(password).toHaveLength(12);

    const me = await fetch(`${server.url}/me`, { headers: { authorization: `Bearer ${session}` } });
    expect(me.status).toBe(401);

    const signIn = await login(server.url, ADMIN_PHONE, password, 'ADMIN_WEB');
    expect(signIn.status).toBe(200);
    expect(await signIn.json()).toMatchObject({ user: { mustChangePassword: true } });
    const events = await pool.query("SELECT 1 FROM security_events WHERE type = 'PASSWORD_RESET'");
    expect(events.rowCount).toBe(1);
  });

  it('refuses a courier account and an unknown phone', async () => {
    await createAuthUser({ phone: '0900000822', role: 'COURIER' });
    expect(runCli('0900000822').status).not.toBe(0);
    expect(runCli('0900000999').status).not.toBe(0);
  });
});
