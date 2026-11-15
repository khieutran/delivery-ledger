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
      await pool.query("UPDATE company_settings SET name = '', address = '', near_minutes = 60, late_minutes = 30, bank_bin = '', bank_account = '', bank_account_name = '', phone = '', updated_by_id = NULL");
    } finally {
      await pool.end();
    }
  });
  beforeEach(async () => {
    await clearAuthTestData();
    await pool.query("UPDATE company_settings SET name = '', address = '', near_minutes = 60, late_minutes = 30, bank_bin = '', bank_account = '', bank_account_name = '', phone = '', updated_by_id = NULL");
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
      bankBin: '',
      bankAccount: '',
      bankAccountName: '',
      phone: '',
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
      bankBin: '',
      bankAccount: '',
      bankAccountName: '',
      phone: '',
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

  describe('số điện thoại công ty (specs/013 US5)', () => {
    const base = { name: 'Công ty', address: '1 Nguyễn Huệ', nearMinutes: 60 };

    it('empty is fine; dots, dashes and spaces are removed; older clients keep the number', async () => {
      expect((await call()('PUT', '/settings', { ...base, phone: '' })).body.phone).toBe('');
      const saved = await call()('PUT', '/settings', { ...base, phone: ' 0900.000-100 ' });
      expect(saved.status).toBe(200);
      expect(saved.body.phone).toBe('0900000100');
      expect((await call()('PUT', '/settings', base)).body.phone).toBe('0900000100');
    });

    it('rejects a wrong number with field "phone"', async () => {
      for (const phone of ['12345', '1900000100', '09000001000', 'abc']) {
        const response = await call()('PUT', '/settings', { ...base, phone });
        expect(response.status).toBe(400);
        expect(response.body).toMatchObject({ field: 'phone', message: 'Số điện thoại cần 10 chữ số, bắt đầu bằng 0' });
      }
    });

    it('the courier sees the company phone in /me/catalog', async () => {
      await call()('PUT', '/settings', { ...base, phone: '0900000100' });
      await createAuthUser({ phone: '0900000937', role: 'COURIER' });
      const courierToken = await loginToken(server.url, '0900000937', 'COURIER_APP');
      const catalog = await apiCaller(server.url, () => courierToken)('GET', '/me/catalog');
      expect(catalog.body.company).toEqual({ name: 'Công ty', address: '1 Nguyễn Huệ', phone: '0900000100' });
    });
  });

  describe('tài khoản nhận tiền (Phase 6)', () => {
    const base = { name: 'Công ty', address: '1 Nguyễn Huệ', nearMinutes: 60 };
    const bank = { bankBin: '970436', bankAccount: '0123456789', bankAccountName: 'CONG TY MAU' };
    const COURIER_PHONE = '0900000936';

    it('saves the bank account, keeps it when an older client leaves it out, and clears it with empty strings', async () => {
      const saved = await call()('PUT', '/settings', { ...base, ...bank, bankAccountName: ' cong ty mau ' });
      expect(saved.status).toBe(200);
      expect(saved.body).toMatchObject(bank);
      expect((await call()('PUT', '/settings', base)).body).toMatchObject(bank);
      const cleared = await call()('PUT', '/settings', { ...base, bankBin: '', bankAccount: '', bankAccountName: '' });
      expect(cleared.body).toMatchObject({ bankBin: '', bankAccount: '', bankAccountName: '' });
    });

    it('rejects an unknown bank, a bad account number or name, and a half-filled account', async () => {
      for (const body of [
        { ...bank, bankBin: '123456' },
        { ...bank, bankAccount: '12345' },
        { ...bank, bankAccount: '12345678901234567890' },
        { ...bank, bankAccount: '01234abc' },
        { ...bank, bankAccountName: 'Công ty Mẫu' },
        { ...bank, bankAccountName: 'X'.repeat(51) },
        { ...bank, bankAccount: '' },
      ]) {
        expect((await call()('PUT', '/settings', { ...base, ...body })).status).toBe(400);
      }
    });

    it('lets couriers read only the payment account', async () => {
      await createAuthUser({ phone: COURIER_PHONE, role: 'COURIER' });
      const courierToken = await loginToken(server.url, COURIER_PHONE, 'COURIER_APP');
      const courier = apiCaller(server.url, () => courierToken);
      expect((await courier('GET', '/me/payment-account')).body).toBeNull();
      await call()('PUT', '/settings', { ...base, ...bank });
      expect((await courier('GET', '/me/payment-account')).body).toEqual({ ...bank, bankName: 'Vietcombank' });
      expect((await courier('GET', '/settings')).status).toBe(403);
      expect((await courier('PUT', '/settings', { ...base, ...bank })).status).toBe(403);
    });
  });
});
