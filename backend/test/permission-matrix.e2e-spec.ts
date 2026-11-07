import { startServer } from './start-server';
import { clearAuthTestData, createAuthUser, loginToken, TEST_PASSWORD } from './support/api';

type Actor = 'anonymous' | 'courier' | 'admin';

interface Case {
  method: string;
  path: string;
  expected: Record<Actor, number>;
  body?: unknown;
}

// Bảng quyền FR-010. `:id` là nhân viên giao được tạo trong beforeEach.
const MATRIX: Case[] = [
  { method: 'GET', path: '/health', expected: { anonymous: 200, courier: 200, admin: 200 } },
  { method: 'GET', path: '/me', expected: { anonymous: 401, courier: 200, admin: 200 } },
  { method: 'POST', path: '/auth/logout', expected: { anonymous: 401, courier: 204, admin: 204 } },
  {
    method: 'POST',
    path: '/me/password',
    body: { currentPassword: TEST_PASSWORD, newPassword: 'NewPass@123' },
    expected: { anonymous: 401, courier: 204, admin: 204 },
  },
  { method: 'GET', path: '/staff', expected: { anonymous: 401, courier: 403, admin: 200 } },
  {
    method: 'POST',
    path: '/staff',
    body: { fullName: 'Nhân Viên Mới', phone: '0900000509' },
    expected: { anonymous: 401, courier: 403, admin: 201 },
  },
  {
    method: 'PATCH',
    path: '/staff/:id',
    body: { fullName: 'Tên Mới' },
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
  { method: 'POST', path: '/staff/:id/lock', expected: { anonymous: 401, courier: 403, admin: 204 } },
  { method: 'POST', path: '/staff/:id/unlock', expected: { anonymous: 401, courier: 403, admin: 204 } },
  {
    method: 'POST',
    path: '/staff/:id/reset-password',
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
];

describe('permission matrix', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let courierId: string;

  beforeAll(async () => { server = await startServer(); });
  afterAll(async () => server?.stop());

  beforeEach(async () => {
    await clearAuthTestData();
    courierId = await createAuthUser({ phone: '0900000501', role: 'COURIER' });
    await createAuthUser({ phone: '0900000502', role: 'ADMIN' });
  });

  async function tokenFor(actor: Actor): Promise<string | null> {
    if (actor === 'courier') return loginToken(server.url, '0900000501', 'COURIER_APP');
    if (actor === 'admin') return loginToken(server.url, '0900000502', 'ADMIN_WEB');
    return null;
  }

  const cases = MATRIX.flatMap(({ method, path, expected, body }) =>
    (Object.keys(expected) as Actor[]).map((actor) => [method, path, actor, expected[actor], body] as const),
  );

  it.each(cases)('%s %s as %s returns %i', async (method, path, actor, status, body) => {
    const token = await tokenFor(actor);
    const response = await fetch(`${server.url}${path.replace(':id', courierId)}`, {
      method,
      headers: {
        ...(token ? { authorization: `Bearer ${token}` } : {}),
        ...(body ? { 'content-type': 'application/json' } : {}),
      },
      body: body ? JSON.stringify(body) : undefined,
    });
    expect(response.status).toBe(status);
  });

  it('does not leak staff data to a courier', async () => {
    const token = await tokenFor('courier');
    const response = await fetch(`${server.url}/staff`, {
      headers: { authorization: `Bearer ${token}` },
    });
    expect(await response.json()).toEqual({ code: 'FORBIDDEN', message: expect.any(String) });
  });

  it.each(['not-a-token', 'Bearer', 'Basic abc'])('rejects authorization header %j', async (header) => {
    const response = await fetch(`${server.url}/me`, { headers: { authorization: header } });
    expect(response.status).toBe(401);
  });
});
