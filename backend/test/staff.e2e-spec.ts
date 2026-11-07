import { startServer } from './start-server';
import { clearAuthTestData, createAuthUser, login, loginToken } from './support/api';

const ADMIN_PHONE = '0900000801';

describe('/staff', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let token: string;
  let adminId: string;

  beforeAll(async () => { server = await startServer(); });
  afterAll(async () => server?.stop());
  beforeEach(async () => {
    await clearAuthTestData();
    adminId = await createAuthUser({ phone: ADMIN_PHONE, role: 'ADMIN' });
    token = await loginToken(server.url, ADMIN_PHONE, 'ADMIN_WEB');
  });

  const call = (method: string, path: string, body?: unknown) =>
    fetch(`${server.url}${path}`, {
      method,
      headers: { authorization: `Bearer ${token}`, 'content-type': 'application/json' },
      body: body === undefined ? undefined : JSON.stringify(body),
    });

  it('lists only couriers and exposes only public fields', async () => {
    const id = await createAuthUser({ phone: '0900000802', role: 'COURIER' });
    const response = await call('GET', '/staff');
    expect(response.status).toBe(200);
    expect(await response.json()).toEqual([
      {
        id,
        fullName: 'Người Mẫu',
        phone: '0900000802',
        role: 'COURIER',
        isActive: true,
        mustChangePassword: false,
      },
    ]);
  });

  it('creates a courier with a temporary password that works and must be changed', async () => {
    const response = await call('POST', '/staff', { fullName: 'Nhân Viên Mới', phone: '090 000-0803' });
    expect(response.status).toBe(201);
    const body = (await response.json()) as {
      user: { phone: string; role: string; mustChangePassword: boolean };
      temporaryPassword: string;
    };
    expect(body.user).toMatchObject({ phone: '0900000803', role: 'COURIER', mustChangePassword: true });
    expect(body.temporaryPassword).toHaveLength(12);

    const signIn = await login(server.url, '0900000803', body.temporaryPassword, 'COURIER_APP');
    expect(signIn.status).toBe(200);

    const list = await (await call('GET', '/staff')).text();
    expect(list).not.toContain(body.temporaryPassword);
  });

  it.each([
    [{ fullName: '', phone: '0900000804' }],
    [{ fullName: '   ', phone: '0900000804' }],
    [{ fullName: 'Tên', phone: '123' }],
    [{ phone: '0900000804' }],
    [{ fullName: 'Tên' }],
  ])('rejects invalid staff %j', async (body) => {
    const response = await call('POST', '/staff', body);
    expect(response.status).toBe(400);
    expect(await response.json()).toMatchObject({ code: 'VALIDATION_ERROR' });
  });

  it('rejects a taken phone on create and on update', async () => {
    const id = await createAuthUser({ phone: '0900000805', role: 'COURIER' });
    const created = await call('POST', '/staff', { fullName: 'Trùng', phone: ADMIN_PHONE });
    expect(created.status).toBe(409);
    expect(await created.json()).toMatchObject({ code: 'PHONE_TAKEN' });

    const updated = await call('PATCH', `/staff/${id}`, { phone: ADMIN_PHONE });
    expect(updated.status).toBe(409);
    expect(await updated.json()).toMatchObject({ code: 'PHONE_TAKEN' });
  });

  it('updates name and phone', async () => {
    const id = await createAuthUser({ phone: '0900000806', role: 'COURIER' });
    const response = await call('PATCH', `/staff/${id}`, { fullName: 'Tên Mới', phone: '0900000807' });
    expect(response.status).toBe(200);
    expect(await response.json()).toMatchObject({ fullName: 'Tên Mới', phone: '0900000807' });
  });

  it.each([
    ['PATCH', '', { fullName: 'Không Được' }],
    ['POST', '/lock', undefined],
    ['POST', '/unlock', undefined],
    ['POST', '/reset-password', undefined],
  ])('treats the admin as not found for %s %s', async (method, suffix, body) => {
    const response = await call(method, `/staff/${adminId}${suffix}`, body);
    expect(response.status).toBe(404);
    expect(await response.json()).toMatchObject({ code: 'NOT_FOUND' });
  });

  it('answers 404 for an id that is not a UUID', async () => {
    const response = await call('POST', '/staff/not-a-uuid/lock');
    expect(response.status).toBe(404);
  });
});
