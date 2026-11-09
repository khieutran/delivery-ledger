import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, createAuthUser, loginToken } from './support/api';
import { testPool } from './support/db';

const pool = testPool();
const ADMIN_PHONE = '0900000935';

describe('company settings', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let token = '';
  let adminId = '';
  const call = () => apiCaller(server.url, () => token);

  beforeAll(async () => {
    server = await startServer();
  });
  afterAll(async () => {
    await server?.stop();
    try {
      await pool.query("UPDATE company_settings SET name = '', address = '', near_minutes = 60, late_minutes = 30, updated_by_id = NULL");
    } finally {
      await pool.end();
    }
  });
  beforeEach(async () => {
    await clearAuthTestData();
    await pool.query("UPDATE company_settings SET name = '', address = '', near_minutes = 60, late_minutes = 30, updated_by_id = NULL");
    adminId = await createAuthUser({ phone: ADMIN_PHONE, role: 'ADMIN' });
    token = await loginToken(server.url, ADMIN_PHONE, 'ADMIN_WEB');
  });

  it('reads the defaults', async () => {
    const response = await call()('GET', '/settings');
    expect(response.status).toBe(200);
    expect(response.body).toEqual({
      name: '',
      address: '',
      nearMinutes: 60,
      lateMinutes: 30,
      updatedAt: expect.any(String),
      updatedBy: null,
    });
  });

  it('saves valid values and records who changed them', async () => {
    const response = await call()('PUT', '/settings', {
      name: '  Công ty Mẫu ',
      address: ' 1 Nguyễn Huệ, Quận 1 ',
      nearMinutes: 90,
      lateMinutes: 45,
    });
    expect(response.status).toBe(200);
    expect(response.body).toEqual({
      name: 'Công ty Mẫu',
      address: '1 Nguyễn Huệ, Quận 1',
      nearMinutes: 90,
      lateMinutes: 45,
      updatedAt: expect.any(String),
      updatedBy: { id: adminId, fullName: 'Người Mẫu' },
    });
    expect((await call()('GET', '/settings')).body.nearMinutes).toBe(90);
  });

  it('keeps the late warning when an older client leaves it out', async () => {
    await call()('PUT', '/settings', { name: 'Công ty', address: '1 Nguyễn Huệ', nearMinutes: 60, lateMinutes: 20 });
    const response = await call()('PUT', '/settings', { name: 'Công ty', address: '1 Nguyễn Huệ', nearMinutes: 60 });
    expect(response.status).toBe(200);
    expect(response.body.lateMinutes).toBe(20);
  });

  it('rejects bad values', async () => {
    const valid = { name: 'Công ty', address: '1 Nguyễn Huệ', nearMinutes: 60 };
    for (const body of [
      { ...valid, name: 'x'.repeat(121) },
      { ...valid, address: 'ab' },
      { ...valid, address: 'x'.repeat(301) },
      { ...valid, nearMinutes: 14 },
      { ...valid, nearMinutes: 241 },
      { ...valid, nearMinutes: 60.5 },
      { ...valid, nearMinutes: '60' },
      { ...valid, lateMinutes: 9 },
      { ...valid, lateMinutes: 121 },
      { ...valid, lateMinutes: 30.5 },
      {},
    ]) {
      expect((await call()('PUT', '/settings', body)).status).toBe(400);
    }
  });
});
