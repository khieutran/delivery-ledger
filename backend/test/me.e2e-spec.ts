import { Pool } from 'pg';
import { startServer } from './start-server';
import { clearAuthTestData, createAuthUser, login, loginToken, TEST_PASSWORD } from './support/api';

const pool = new Pool({ connectionString: process.env.TEST_DATABASE_URL });
const PHONE = '0900000601';
const NEW_PASSWORD = 'NewPass@123';

describe('POST /me/password', () => {
  let server: Awaited<ReturnType<typeof startServer>>;

  beforeAll(async () => { server = await startServer(); });
  afterAll(async () => { await server?.stop(); await pool.end(); });
  beforeEach(async () => {
    await clearAuthTestData();
    await createAuthUser({ phone: PHONE, role: 'COURIER' });
  });

  const change = (token: string | null, body: unknown) =>
    fetch(`${server.url}/me/password`, {
      method: 'POST',
      headers: {
        'content-type': 'application/json',
        ...(token ? { authorization: `Bearer ${token}` } : {}),
      },
      body: JSON.stringify(body),
    });
  const me = (token: string) =>
    fetch(`${server.url}/me`, { headers: { authorization: `Bearer ${token}` } });

  it('requires a session', async () => {
    const response = await change(null, { currentPassword: TEST_PASSWORD, newPassword: NEW_PASSWORD });
    expect(response.status).toBe(401);
  });

  it('rejects a wrong current password and keeps the old one', async () => {
    const token = await loginToken(server.url, PHONE, 'COURIER_APP');
    const response = await change(token, { currentPassword: 'Wrong@1234', newPassword: NEW_PASSWORD });
    expect(response.status).toBe(400);
    expect(await response.json()).toMatchObject({ code: 'WRONG_CURRENT_PASSWORD' });
    expect((await login(server.url, PHONE, TEST_PASSWORD, 'COURIER_APP')).status).toBe(200);
  });

  it.each([
    ['too short', 'Ab1@'],
    ['same as current', TEST_PASSWORD],
    ['same as phone', PHONE],
  ])('rejects a new password that is %s', async (_name, newPassword) => {
    const token = await loginToken(server.url, PHONE, 'COURIER_APP');
    const response = await change(token, { currentPassword: TEST_PASSWORD, newPassword });
    expect(response.status).toBe(400);
    const body = (await response.json()) as { code: string; message: string };
    expect(body.code).toBe('WEAK_PASSWORD');
    expect(body.message).toMatch(/[À-ỹ]/);
  });

  it.each([[{}], [{ currentPassword: TEST_PASSWORD }], [{ currentPassword: 1, newPassword: 2 }]])(
    'rejects invalid body %j',
    async (body) => {
      const token = await loginToken(server.url, PHONE, 'COURIER_APP');
      const response = await change(token, body);
      expect(response.status).toBe(400);
      expect(await response.json()).toMatchObject({ code: 'VALIDATION_ERROR' });
    },
  );

  it('changes the password, keeps this session, revokes others, and logs the event', async () => {
    const current = await loginToken(server.url, PHONE, 'COURIER_APP');
    const other = await loginToken(server.url, PHONE, 'COURIER_APP');

    const response = await change(current, { currentPassword: TEST_PASSWORD, newPassword: NEW_PASSWORD });
    expect(response.status).toBe(204);

    expect((await me(current)).status).toBe(200);
    expect((await me(other)).status).toBe(401);
    expect((await login(server.url, PHONE, TEST_PASSWORD, 'COURIER_APP')).status).toBe(401);
    expect((await login(server.url, PHONE, NEW_PASSWORD, 'COURIER_APP')).status).toBe(200);

    const events = await pool.query("SELECT 1 FROM security_events WHERE type = 'PASSWORD_CHANGED'");
    expect(events.rowCount).toBe(1);
  });
});
