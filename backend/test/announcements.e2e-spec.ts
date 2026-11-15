import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, createAuthUser, loginToken } from './support/api';
import { testPool } from './support/db';

// Thông báo công ty (specs/013 US3, FR-012..FR-016, contracts/api.md).
describe('announcements (specs/013 US3)', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let adminToken = '';
  let courierToken = '';
  let courierId = '';
  let admin: ReturnType<typeof apiCaller>;
  let courier: ReturnType<typeof apiCaller>;
  const pool = testPool();

  const post = (title = 'Từ 20/11 nhận hàng lúc 7:00', body = 'Kho mở cửa lúc 7:00 thay vì 7:30.') =>
    admin('POST', '/announcements', { title, body });

  /** Gửi chạy nền: chờ hết dòng PENDING rồi đọc các thông báo đẩy. */
  async function pushes() {
    for (let attempt = 0; attempt < 50; attempt++) {
      if ((await pool.query("SELECT 1 FROM notifications WHERE status = 'PENDING'")).rowCount === 0) break;
      await new Promise((resolve) => setTimeout(resolve, 50));
    }
    const result = await pool.query<{ to: string; kind: string; title: string; body: string; data: unknown }>(
      `SELECT u.phone AS "to", n.kind, n.title, n.body, n.data FROM notifications n
       JOIN users u ON u.id = n.recipient_id ORDER BY u.phone`,
    );
    return result.rows;
  }

  beforeAll(async () => {
    server = await startServer();
    admin = apiCaller(server.url, () => adminToken);
    courier = apiCaller(server.url, () => courierToken);
  });
  afterAll(async () => {
    await clearAuthTestData();
    await pool.end();
    await server?.stop();
  });
  beforeEach(async () => {
    await clearAuthTestData();
    await createAuthUser({ phone: '0900000781', role: 'ADMIN' });
    courierId = await createAuthUser({ phone: '0900000782', role: 'COURIER' });
    await createAuthUser({ phone: '0900000783', role: 'COURIER' });
    await createAuthUser({ phone: '0900000784', role: 'COURIER', isActive: false });
    adminToken = await loginToken(server.url, '0900000781', 'ADMIN_WEB');
    courierToken = await loginToken(server.url, '0900000782', 'COURIER_APP');
  });

  describe('manager', () => {
    it('validates title 1–120 and body 1–2000 characters', async () => {
      expect((await post('', 'Nội dung')).status).toBe(400);
      expect((await post('   ', 'Nội dung')).status).toBe(400);
      expect((await post('x'.repeat(121), 'Nội dung')).status).toBe(400);
      expect((await post('Tiêu đề', '')).status).toBe(400);
      expect((await post('Tiêu đề', 'x'.repeat(2001))).status).toBe(400);
      expect((await post('x'.repeat(120), 'x'.repeat(2000))).status).toBe(201);
    });

    it('posting pushes one ANNOUNCEMENT to every active courier, not to locked accounts or managers', async () => {
      const created = await post('  Từ 20/11 nhận hàng lúc 7:00 ', 'Kho mở cửa lúc 7:00.');
      expect(created.status).toBe(201);
      expect(created.body).toEqual({
        id: expect.any(String),
        title: 'Từ 20/11 nhận hàng lúc 7:00',
        body: 'Kho mở cửa lúc 7:00.',
        createdAt: expect.any(String),
        editedAt: null,
      });
      const sent = await pushes();
      expect(sent.map((row) => row.to)).toEqual(['0900000782', '0900000783']);
      expect(sent[0]).toMatchObject({
        kind: 'ANNOUNCEMENT',
        title: 'Thông báo mới',
        body: 'Từ 20/11 nhận hàng lúc 7:00',
        data: { route: `announcement/${created.body.id}`, announcementId: created.body.id },
      });
    });

    it('editing sets editedAt and sends no new push', async () => {
      const id = (await post()).body.id;
      await pushes();
      await pool.query('DELETE FROM notifications');
      const edited = await admin('PATCH', `/announcements/${id}`, { body: 'Kho mở cửa lúc 6:45.' });
      expect(edited.status).toBe(200);
      expect(edited.body.body).toBe('Kho mở cửa lúc 6:45.');
      expect(edited.body.editedAt).toEqual(expect.any(String));
      expect(await pushes()).toEqual([]);
      expect((await admin('PATCH', `/announcements/${id}`, { title: '' })).status).toBe(400);
      expect((await admin('PATCH', `/announcements/${id}`, {})).status).toBe(400);
    });

    it('removing hides it; removing twice is 404; list is newest first', async () => {
      const first = (await post('Thông báo một')).body.id;
      await new Promise((resolve) => setTimeout(resolve, 20));
      const second = (await post('Thông báo hai')).body.id;
      const third = (await post('Thông báo ba')).body.id;
      expect((await admin('DELETE', `/announcements/${third}`)).status).toBe(204);
      expect((await admin('DELETE', `/announcements/${third}`)).status).toBe(404);
      expect((await admin('PATCH', `/announcements/${third}`, { title: 'Sửa' })).status).toBe(404);
      const list = await admin('GET', '/announcements');
      expect(list.body.map((row: { id: string }) => row.id)).toEqual([second, first]);
      const mine = await courier('GET', '/me/announcements');
      expect(mine.body.items.map((row: { id: string }) => row.id)).toEqual([second, first]);
    });
  });

  describe('courier', () => {
    it('lists with read flags and unread count; marking read is idempotent and shared across devices', async () => {
      const first = (await post('Thông báo một')).body.id;
      await new Promise((resolve) => setTimeout(resolve, 20));
      const second = (await post('Thông báo hai')).body.id;
      const list = await courier('GET', '/me/announcements');
      expect(list.status).toBe(200);
      expect(list.body).toEqual({
        items: [
          { id: second, title: 'Thông báo hai', body: expect.any(String), createdAt: expect.any(String), editedAt: null, read: false },
          { id: first, title: 'Thông báo một', body: expect.any(String), createdAt: expect.any(String), editedAt: null, read: false },
        ],
        unreadCount: 2,
      });

      expect((await courier('POST', `/me/announcements/${first}/read`)).status).toBe(204);
      expect((await courier('POST', `/me/announcements/${first}/read`)).status).toBe(204);

      // Máy thứ hai của cùng nhân viên thấy đã đọc.
      const otherDevice = await loginToken(server.url, '0900000782', 'COURIER_APP');
      const again = await apiCaller(server.url, () => otherDevice)('GET', '/me/announcements');
      expect(again.body.unreadCount).toBe(1);
      expect(again.body.items[1].read).toBe(true);
      const rows = await pool.query('SELECT 1 FROM announcement_reads WHERE user_id = $1', [courierId]);
      expect(rows.rowCount).toBe(1);
    });

    it('a courier created later still sees older notices as unread', async () => {
      await post();
      await createAuthUser({ phone: '0900000785', role: 'COURIER' });
      const late = await loginToken(server.url, '0900000785', 'COURIER_APP');
      const list = await apiCaller(server.url, () => late)('GET', '/me/announcements');
      expect(list.body.unreadCount).toBe(1);
    });

    it('marking a removed or unknown notice is 404', async () => {
      const id = (await post()).body.id;
      await admin('DELETE', `/announcements/${id}`);
      expect((await courier('POST', `/me/announcements/${id}/read`)).status).toBe(404);
      expect((await courier('POST', '/me/announcements/00000000-0000-0000-0000-000000000000/read')).status).toBe(404);
      expect((await courier('POST', '/me/announcements/abc/read')).status).toBe(404);
    });
  });
});
