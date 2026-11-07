import { Pool } from 'pg';
import { startServer } from './start-server';
import { clearAuthTestData, createAuthUser, login, TEST_PASSWORD } from './support/api';

const pool = new Pool({ connectionString: process.env.TEST_DATABASE_URL });

describe('POST /auth/login', () => {
  let server: Awaited<ReturnType<typeof startServer>>;

  beforeAll(async () => { server = await startServer(); });
  afterAll(async () => { await server?.stop(); await pool.end(); });
  beforeEach(async () => clearAuthTestData());

  async function events(): Promise<string[]> {
    const result = await pool.query<{ type: string }>('SELECT type FROM security_events ORDER BY created_at');
    return result.rows.map((row) => row.type);
  }

  it('returns a token and the exact public profile', async () => {
    const id = await createAuthUser({ phone: '0900000101', role: 'COURIER' });
    const response = await login(server.url, '0900000101', TEST_PASSWORD, 'COURIER_APP');
    expect(response.status).toBe(200);
    const body = (await response.json()) as Record<string, unknown>;
    expect(Object.keys(body).sort()).toEqual(['token', 'user']);
    expect(body.token).toEqual(expect.any(String));
    expect(body.user).toEqual({
      id,
      fullName: 'Người Mẫu',
      phone: '0900000101',
      role: 'COURIER',
      isActive: true,
      mustChangePassword: false,
    });
    expect(await events()).toEqual(['LOGIN_SUCCESS']);
  });

  it('accepts a phone typed with spaces and dashes', async () => {
    await createAuthUser({ phone: '0900000102', role: 'ADMIN' });
    const response = await login(server.url, ' 090 000-0102 ', TEST_PASSWORD, 'ADMIN_WEB');
    expect(response.status).toBe(200);
  });

  it('answers identically for wrong password, unknown phone, and locked account', async () => {
    await createAuthUser({ phone: '0900000103', role: 'COURIER' });
    await createAuthUser({ phone: '0900000104', role: 'COURIER', isActive: false });
    const answers = await Promise.all([
      login(server.url, '0900000103', 'Wrong@1234', 'COURIER_APP'),
      login(server.url, '0900000999', TEST_PASSWORD, 'COURIER_APP'),
      login(server.url, '0900000104', TEST_PASSWORD, 'COURIER_APP'),
    ]);
    const bodies = await Promise.all(answers.map((answer) => answer.json()));
    expect(answers.map((answer) => answer.status)).toEqual([401, 401, 401]);
    expect(bodies[0]).toEqual({ code: 'INVALID_CREDENTIALS', message: expect.any(String) });
    expect(bodies[1]).toEqual(bodies[0]);
    expect(bodies[2]).toEqual(bodies[0]);
    expect((await events()).every((type) => type === 'LOGIN_FAILURE')).toBe(true);
    expect(await events()).toHaveLength(3);
  });

  it('reports the wrong app only after the password is correct', async () => {
    await createAuthUser({ phone: '0900000105', role: 'COURIER' });
    await createAuthUser({ phone: '0900000106', role: 'ADMIN' });

    const courierOnWeb = await login(server.url, '0900000105', TEST_PASSWORD, 'ADMIN_WEB');
    expect(courierOnWeb.status).toBe(403);
    expect(await courierOnWeb.json()).toMatchObject({ code: 'WRONG_APP' });

    const adminOnApp = await login(server.url, '0900000106', TEST_PASSWORD, 'COURIER_APP');
    expect(adminOnApp.status).toBe(403);

    const wrongPassword = await login(server.url, '0900000105', 'Wrong@1234', 'ADMIN_WEB');
    expect(wrongPassword.status).toBe(401);
    expect(await wrongPassword.json()).toMatchObject({ code: 'INVALID_CREDENTIALS' });
  });

  it.each([
    [{ password: TEST_PASSWORD, app: 'ADMIN_WEB' }],
    [{ phone: '0900000107', app: 'ADMIN_WEB' }],
    [{ phone: '0900000107', password: TEST_PASSWORD }],
    [{ phone: '0900000107', password: TEST_PASSWORD, app: 'OTHER' }],
    [{ phone: 1, password: TEST_PASSWORD, app: 'ADMIN_WEB' }],
  ])('rejects invalid body %j', async (body) => {
    const response = await fetch(`${server.url}/auth/login`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify(body),
    });
    expect(response.status).toBe(400);
    expect(await response.json()).toMatchObject({ code: 'VALIDATION_ERROR' });
  });
});
