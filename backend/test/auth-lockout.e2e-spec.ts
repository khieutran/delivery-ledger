import { Pool } from 'pg';
import { startServer } from './start-server';
import { clearAuthTestData, createAuthUser, login, TEST_PASSWORD } from './support/api';

const pool = new Pool({ connectionString: process.env.TEST_DATABASE_URL });
const PHONE = '0900000201';

describe('login lockout', () => {
  let server: Awaited<ReturnType<typeof startServer>>;

  beforeAll(async () => { server = await startServer(); });
  afterAll(async () => { await server?.stop(); await pool.end(); });
  beforeEach(async () => {
    await clearAuthTestData();
    await createAuthUser({ phone: PHONE, role: 'COURIER' });
  });

  async function failTimes(count: number): Promise<void> {
    for (let index = 0; index < count; index++) {
      await login(server.url, PHONE, 'Wrong@1234', 'COURIER_APP');
    }
  }

  it('rejects the right password after five failures, with the same answer', async () => {
    await failTimes(5);
    const response = await login(server.url, PHONE, TEST_PASSWORD, 'COURIER_APP');
    expect(response.status).toBe(401);
    expect(await response.json()).toMatchObject({ code: 'INVALID_CREDENTIALS' });
  });

  it('allows login once the lock has passed', async () => {
    await failTimes(5);
    await pool.query(`UPDATE users SET locked_until = now() - interval '1 minute' WHERE phone = $1`, [PHONE]);
    const response = await login(server.url, PHONE, TEST_PASSWORD, 'COURIER_APP');
    expect(response.status).toBe(200);
  });

  it('locks for about fifteen minutes', async () => {
    await failTimes(5);
    const result = await pool.query<{ minutes: number }>(
      `SELECT EXTRACT(EPOCH FROM (locked_until - now())) / 60 AS minutes FROM users WHERE phone = $1`,
      [PHONE],
    );
    expect(Number(result.rows[0].minutes)).toBeGreaterThan(14);
    expect(Number(result.rows[0].minutes)).toBeLessThanOrEqual(15);
  });

  it('clears the counter after a successful login', async () => {
    await failTimes(4);
    expect((await login(server.url, PHONE, TEST_PASSWORD, 'COURIER_APP')).status).toBe(200);
    await failTimes(4);
    expect((await login(server.url, PHONE, TEST_PASSWORD, 'COURIER_APP')).status).toBe(200);
  });

  it('counts simultaneous failures', async () => {
    await Promise.all(
      Array.from({ length: 5 }, () => login(server.url, PHONE, 'Wrong@1234', 'COURIER_APP')),
    );
    expect((await login(server.url, PHONE, TEST_PASSWORD, 'COURIER_APP')).status).toBe(401);
  });
});
