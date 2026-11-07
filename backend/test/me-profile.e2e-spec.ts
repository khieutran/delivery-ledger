import { startServer } from './start-server';
import { clearAuthTestData, createAuthUser, loginToken } from './support/api';

describe('GET /me', () => {
  let server: Awaited<ReturnType<typeof startServer>>;

  beforeAll(async () => { server = await startServer(); });
  afterAll(async () => server?.stop());
  beforeEach(async () => clearAuthTestData());

  it('returns only the public profile of the signed-in user', async () => {
    const id = await createAuthUser({ phone: '0900000401', role: 'ADMIN' });
    const token = await loginToken(server.url, '0900000401', 'ADMIN_WEB');
    const response = await fetch(`${server.url}/me`, { headers: { authorization: `Bearer ${token}` } });
    expect(response.status).toBe(200);
    expect(await response.json()).toEqual({
      id,
      fullName: 'Người Mẫu',
      phone: '0900000401',
      role: 'ADMIN',
      isActive: true,
      mustChangePassword: false,
    });
  });

  it('requires a session', async () => {
    const response = await fetch(`${server.url}/me`);
    expect(response.status).toBe(401);
  });
});
