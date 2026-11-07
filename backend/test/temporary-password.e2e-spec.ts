import { startServer } from './start-server';
import { clearAuthTestData, createAuthUser, loginToken, TEST_PASSWORD } from './support/api';

const PHONE = '0900000701';

describe('temporary password', () => {
  let server: Awaited<ReturnType<typeof startServer>>;

  beforeAll(async () => { server = await startServer(); });
  afterAll(async () => server?.stop());
  beforeEach(async () => {
    await clearAuthTestData();
    await createAuthUser({ phone: PHONE, role: 'COURIER', mustChangePassword: true });
  });

  it('reports the flag on login and on /me', async () => {
    const token = await loginToken(server.url, PHONE, 'COURIER_APP');
    const response = await fetch(`${server.url}/me`, { headers: { authorization: `Bearer ${token}` } });
    expect(response.status).toBe(200);
    expect(await response.json()).toMatchObject({ mustChangePassword: true });
  });

  it('can log out', async () => {
    const token = await loginToken(server.url, PHONE, 'COURIER_APP');
    const response = await fetch(`${server.url}/auth/logout`, {
      method: 'POST',
      headers: { authorization: `Bearer ${token}` },
    });
    expect(response.status).toBe(204);
  });

  it('blocks every other function with PASSWORD_CHANGE_REQUIRED', async () => {
    await createAuthUser({ phone: '0900000702', role: 'ADMIN', mustChangePassword: true });
    const token = await loginToken(server.url, '0900000702', 'ADMIN_WEB');
    for (const path of ['/staff', '/orders', '/packages', '/templates']) {
      const response = await fetch(`${server.url}${path}`, { headers: { authorization: `Bearer ${token}` } });
      expect({ path, status: response.status }).toEqual({ path, status: 403 });
      expect(await response.json()).toMatchObject({ code: 'PASSWORD_CHANGE_REQUIRED' });
    }
  });

  it('clears the flag after changing the password', async () => {
    const token = await loginToken(server.url, PHONE, 'COURIER_APP');
    const change = await fetch(`${server.url}/me/password`, {
      method: 'POST',
      headers: { 'content-type': 'application/json', authorization: `Bearer ${token}` },
      body: JSON.stringify({ currentPassword: TEST_PASSWORD, newPassword: 'NewPass@123' }),
    });
    expect(change.status).toBe(204);
    const response = await fetch(`${server.url}/me`, { headers: { authorization: `Bearer ${token}` } });
    expect(await response.json()).toMatchObject({ mustChangePassword: false });
  });
});
