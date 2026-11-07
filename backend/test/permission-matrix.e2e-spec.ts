import { startServer } from './start-server';
import { clearAuthTestData, createAuthUser, loginToken } from './support/api';

type Actor = 'anonymous' | 'courier' | 'admin';

interface Case {
  method: string;
  path: string;
  expected: Record<Actor, number>;
}

// Bảng quyền FR-010. Các route /staff được thêm cùng lúc với chức năng ở US3.
const MATRIX: Case[] = [
  { method: 'GET', path: '/health', expected: { anonymous: 200, courier: 200, admin: 200 } },
  { method: 'GET', path: '/me', expected: { anonymous: 401, courier: 200, admin: 200 } },
  { method: 'POST', path: '/auth/logout', expected: { anonymous: 401, courier: 204, admin: 204 } },
];

describe('permission matrix', () => {
  let server: Awaited<ReturnType<typeof startServer>>;

  beforeAll(async () => { server = await startServer(); });
  afterAll(async () => server?.stop());

  beforeEach(async () => {
    await clearAuthTestData();
    await createAuthUser({ phone: '0900000501', role: 'COURIER' });
    await createAuthUser({ phone: '0900000502', role: 'ADMIN' });
  });

  async function tokenFor(actor: Actor): Promise<string | null> {
    if (actor === 'courier') return loginToken(server.url, '0900000501', 'COURIER_APP');
    if (actor === 'admin') return loginToken(server.url, '0900000502', 'ADMIN_WEB');
    return null;
  }

  const cases = MATRIX.flatMap(({ method, path, expected }) =>
    (Object.keys(expected) as Actor[]).map((actor) => [method, path, actor, expected[actor]] as const),
  );

  it.each(cases)('%s %s as %s returns %i', async (method, path, actor, status) => {
    const token = await tokenFor(actor);
    const response = await fetch(`${server.url}${path}`, {
      method,
      headers: token ? { authorization: `Bearer ${token}` } : {},
    });
    expect(response.status).toBe(status);
  });

  it.each(['not-a-token', 'Bearer', 'Basic abc'])('rejects authorization header %j', async (header) => {
    const response = await fetch(`${server.url}/me`, { headers: { authorization: header } });
    expect(response.status).toBe(401);
  });
});
