import { startServer } from './start-server';
import { clearAuthTestData, createAuthUser } from './support/api';
import { testPool } from './support/db';
import { setDay } from './support/schedules';

// Nhắc đăng ký lịch 08:00 Chủ nhật cho tuần kế tiếp (specs/014 US4, FR-010, research R8).
// Mỗi trường hợp bật máy chủ test với một giờ giả; nhắc chạy ngay lúc khởi động rồi mỗi phút.
const NEXT = '2026-11-16';
const at = (vn: string) => new Date(`${vn}+07:00`).toISOString();

describe('Sunday schedule reminder (specs/014 US4)', () => {
  const pool = testPool();
  let waiting = '';
  let sent = '';
  let locked = '';
  let adminId = '';

  const reminders = async () =>
    (
      await pool.query<{ recipient_id: string; title: string; body: string; data: { route: string } }>(
        "SELECT recipient_id, title, body, data FROM notifications WHERE kind = 'SCHEDULE_REMINDER' ORDER BY created_at",
      )
    ).rows;

  /** Bật máy chủ ở giờ giả rồi tắt ngay; nhắc lúc khởi động đã xong trước khi máy chủ nhận request. */
  async function bootAt(vn: string): Promise<void> {
    const server = await startServer({ SCHEDULE_FAKE_NOW: at(vn), SCHEDULE_REMINDERS: 'on' });
    await server.stop();
  }

  afterAll(async () => {
    await clearAuthTestData();
    await pool.end();
  });
  beforeEach(async () => {
    await clearAuthTestData();
    adminId = await createAuthUser({ phone: '0900000991', role: 'ADMIN' });
    waiting = await createAuthUser({ phone: '0900000992', role: 'COURIER' });
    sent = await createAuthUser({ phone: '0900000993', role: 'COURIER' });
    locked = await createAuthUser({ phone: '0900000994', role: 'COURIER', isActive: false });
    await setDay(sent, NEXT, true, true);
  });

  it('does nothing at 07:59 Sunday, reminds only active couriers without next week at 08:00', async () => {
    await bootAt('2026-11-15T07:59:00');
    expect(await reminders()).toEqual([]);

    await bootAt('2026-11-15T08:00:00');
    const rows = await reminders();
    expect(rows.map((row) => row.recipient_id)).toEqual([waiting]);
    expect(rows[0]).toMatchObject({
      title: 'Đăng ký lịch tuần sau',
      body: 'Tuần 16/11–22/11, đăng ký trước 12:00 hôm nay',
      data: { route: `schedule?week=${NEXT}` },
    });
    expect([adminId, sent, locked].some((id) => rows.some((row) => row.recipient_id === id))).toBe(false);
  });

  it('a restart at 08:05 does not send again; a server first up at 09:30 still catches up', async () => {
    await bootAt('2026-11-15T08:00:00');
    await bootAt('2026-11-15T08:05:00');
    expect(await reminders()).toHaveLength(1);

    await clearAuthTestData();
    waiting = await createAuthUser({ phone: '0900000992', role: 'COURIER' });
    await bootAt('2026-11-15T09:30:00');
    expect((await reminders()).map((row) => row.recipient_id)).toEqual([waiting]);
  });

  it('never reminds from 12:00 Sunday, on Monday or on other days', async () => {
    await bootAt('2026-11-15T12:00:00');
    await bootAt('2026-11-16T08:00:00');
    await bootAt('2026-11-14T08:00:00');
    expect(await reminders()).toEqual([]);
  });

  it('SCHEDULE_REMINDERS=off (default for e2e servers) sends nothing even at 08:00 Sunday', async () => {
    const server = await startServer({ SCHEDULE_FAKE_NOW: at('2026-11-15T08:00:00') });
    await server.stop();
    expect(await reminders()).toEqual([]);
  });
});
