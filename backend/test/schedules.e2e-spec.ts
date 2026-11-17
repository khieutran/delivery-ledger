import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, loginToken } from './support/api';
import { testPool } from './support/db';
import { insertOrders } from './support/orders';

// Lịch làm việc (specs/014). Giờ cố định: Chủ nhật 15/11/2026 09:00 giờ Việt Nam (research R12).
// Tuần này 09/11–15/11 đã khóa hết; tuần kế tiếp 16/11–22/11 còn đổi được (16/11 khóa lúc 12:00 hôm nay).
const NOW = '2026-11-15T02:00:00.000Z';
const NEXT = '2026-11-16';
const THIS = '2026-11-09';

type Day = { date: string; morning: boolean; afternoon: boolean; note: string };
const week = (start: string, pick: (index: number) => Partial<Day> = () => ({})): Day[] =>
  Array.from({ length: 7 }, (_, index) => {
    const date = new Date(Date.parse(`${start}T00:00:00Z`) + index * 86_400_000).toISOString().slice(0, 10);
    return { date, morning: false, afternoon: false, note: '', ...pick(index) };
  });

describe('work schedule (specs/014)', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let courierToken = '';
  let adminToken = '';
  let courierId = '';
  let adminId = '';
  let courier: ReturnType<typeof apiCaller>;
  let admin: ReturnType<typeof apiCaller>;
  const pool = testPool();

  /** Đơn đang giữ của nhân viên, chia thẳng bằng SQL (chặn chia đơn là US3). */
  async function heldOrder(date: string, time: string | null): Promise<string> {
    const [id] = await insertOrders(adminId, [{ date, time }]);
    await pool.query("UPDATE orders SET status = 'ASSIGNED', assignee_id = $1, assigned_at = now() WHERE id = $2", [
      courierId,
      id,
    ]);
    const code = await pool.query<{ number: number }>('SELECT number FROM orders WHERE id = $1', [id]);
    return `DH${String(code.rows[0].number).padStart(6, '0')}`;
  }

  beforeAll(async () => {
    server = await startServer({ SCHEDULE_FAKE_NOW: NOW });
    courier = apiCaller(server.url, () => courierToken);
    admin = apiCaller(server.url, () => adminToken);
  });
  afterAll(async () => {
    await clearOrderTestData();
    await pool.end();
    await server?.stop();
  });
  beforeEach(async () => {
    await clearOrderTestData();
    await clearAuthTestData();
    adminId = await createAuthUser({ phone: '0900000971', role: 'ADMIN' });
    courierId = await createAuthUser({ phone: '0900000972', role: 'COURIER' });
    courierToken = await loginToken(server.url, '0900000972', 'COURIER_APP');
    adminToken = await loginToken(server.url, '0900000971', 'ADMIN_WEB');
  });

  describe('courier', () => {
    it('defaults to next week with 7 empty days; only this week and next week are allowed', async () => {
      const response = await courier('GET', '/me/schedule');
      expect(response.status).toBe(200);
      expect(response.body).toMatchObject({
        weekStart: NEXT,
        submittedAt: null,
        version: null,
        serverTime: NOW,
      });
      expect(response.body.days).toHaveLength(7);
      expect(response.body.days[0]).toEqual({
        date: NEXT,
        morning: false,
        afternoon: false,
        note: '',
        lockedAt: '2026-11-15T05:00:00.000Z',
        locked: false,
        orders: { morning: [], afternoon: [] },
      });
      expect(
        (await courier('GET', `/me/schedule?week=${THIS}`)).body.days.every((day: { locked: boolean }) => day.locked),
      ).toBe(true);
      expect((await courier('GET', '/me/schedule?week=2026-11-23')).body.code).toBe('WEEK_OUT_OF_RANGE');
      expect((await courier('GET', '/me/schedule?week=2026-11-17')).status).toBe(400);
    });

    it('saves shifts and notes, takes effect at once, records changes only for changed days', async () => {
      const saved = await courier('PUT', '/me/schedule', {
        weekStart: NEXT,
        baseVersion: null,
        days: week(NEXT, (index) =>
          index === 0
            ? { morning: true, afternoon: true }
            : index === 5
              ? { afternoon: true, note: 'Về trước 20:00' }
              : {},
        ),
      });
      expect(saved.status).toBe(200);
      expect(saved.body.submittedAt).toEqual(expect.any(String));
      expect(saved.body.version).toEqual(expect.any(String));
      expect(saved.body.days[0]).toMatchObject({
        morning: true,
        afternoon: true,
      });
      expect(saved.body.days[5]).toMatchObject({
        afternoon: true,
        note: 'Về trước 20:00',
      });
      const changes = await pool.query<{ day: string }>(
        'SELECT day::text AS day FROM work_day_changes WHERE user_id = $1 ORDER BY day',
        [courierId],
      );
      expect(changes.rows.map((row) => row.day)).toEqual(['2026-11-16', '2026-11-21']);

      const again = await courier('PUT', '/me/schedule', {
        weekStart: NEXT,
        baseVersion: saved.body.version,
        days: week(NEXT, (index) =>
          index === 0 ? { morning: true } : index === 5 ? { afternoon: true, note: 'Về trước 20:00' } : {},
        ),
      });
      expect(again.status).toBe(200);
      expect(again.body.days[0]).toMatchObject({
        morning: true,
        afternoon: false,
      });
      expect(again.body.version).not.toBe(saved.body.version);
      expect((await pool.query('SELECT 1 FROM work_day_changes WHERE user_id = $1', [courierId])).rowCount).toBe(3);
    });

    it('a week sent with no shift is "off all week", different from not registered', async () => {
      const off = await courier('PUT', '/me/schedule', {
        weekStart: NEXT,
        baseVersion: null,
        days: week(NEXT),
      });
      expect(off.status).toBe(200);
      expect(off.body.submittedAt).toEqual(expect.any(String));
      expect(off.body.days.every((day: Day) => !day.morning && !day.afternoon)).toBe(true);
    });

    it('rejects a stale base version without writing anything (research R13)', async () => {
      const first = await courier('PUT', '/me/schedule', {
        weekStart: NEXT,
        baseVersion: null,
        days: week(NEXT, () => ({ morning: true })),
      });
      // Quản lý sửa sau khi nhân viên tải.
      await pool.query(
        "UPDATE work_days SET afternoon = true, updated_at = now() + interval '1 second', updated_by_id = $2 WHERE user_id = $1 AND day = '2026-11-18'",
        [courierId, adminId],
      );
      const stale = await courier('PUT', '/me/schedule', {
        weekStart: NEXT,
        baseVersion: first.body.version,
        days: week(NEXT, () => ({ morning: false })),
      });
      expect(stale.status).toBe(409);
      expect(stale.body.code).toBe('SCHEDULE_STALE');
      const day = await pool.query(
        "SELECT morning, afternoon FROM work_days WHERE user_id = $1 AND day = '2026-11-17'",
        [courierId],
      );
      expect(day.rows[0]).toEqual({ morning: true, afternoon: false });
    });

    it('a locked day cannot change; sending its old value is fine', async () => {
      const locked = await courier('PUT', '/me/schedule', {
        weekStart: THIS,
        baseVersion: null,
        days: week(THIS, (index) => (index === 3 ? { morning: true } : {})),
      });
      expect(locked.status).toBe(409);
      expect(locked.body).toMatchObject({
        code: 'DAY_LOCKED',
        dates: ['2026-11-12'],
      });
      const unchanged = await courier('PUT', '/me/schedule', {
        weekStart: THIS,
        baseVersion: null,
        days: week(THIS),
      });
      expect(unchanged.status).toBe(200);
    });

    it('a shift with held orders cannot be dropped; orders show per shift', async () => {
      await courier('PUT', '/me/schedule', {
        weekStart: NEXT,
        baseVersion: null,
        days: week(NEXT, (index) =>
          index === 2 ? { morning: true, afternoon: true } : index === 3 ? { afternoon: true } : {},
        ),
      });
      const afternoonCode = await heldOrder('2026-11-18', '15:00');
      const allDayCode = await heldOrder('2026-11-19', null);
      const current = await courier('GET', `/me/schedule?week=${NEXT}`);
      expect(current.body.days[2].orders).toEqual({
        morning: [],
        afternoon: [afternoonCode],
      });
      expect(current.body.days[3].orders).toEqual({
        morning: [allDayCode],
        afternoon: [allDayCode],
      });

      const drop = await courier('PUT', '/me/schedule', {
        weekStart: NEXT,
        baseVersion: current.body.version,
        days: week(NEXT, (index) => (index === 2 ? { morning: true } : {})),
      });
      expect(drop.status).toBe(409);
      expect(drop.body.code).toBe('SHIFT_HAS_ORDERS');
      expect(drop.body.shifts).toEqual([
        { date: '2026-11-18', shift: 'AFTERNOON', orders: [afternoonCode] },
        { date: '2026-11-19', shift: 'DAY', orders: [allDayCode] },
      ]);
      // Đơn cả ngày: còn một ca là được.
      const swap = await courier('PUT', '/me/schedule', {
        weekStart: NEXT,
        baseVersion: current.body.version,
        days: week(NEXT, (index) =>
          index === 2 ? { morning: true, afternoon: true } : index === 3 ? { morning: true } : {},
        ),
      });
      expect(swap.status).toBe(200);
    });

    it('validates the body', async () => {
      const short = await courier('PUT', '/me/schedule', {
        weekStart: NEXT,
        baseVersion: null,
        days: week(NEXT).slice(0, 6),
      });
      expect(short.status).toBe(400);
      const longNote = await courier('PUT', '/me/schedule', {
        weekStart: NEXT,
        baseVersion: null,
        days: week(NEXT, (index) => (index === 0 ? { note: 'x'.repeat(201) } : {})),
      });
      expect(longNote.status).toBe(400);
      const otherWeek = await courier('PUT', '/me/schedule', {
        weekStart: '2026-11-23',
        baseVersion: null,
        days: week('2026-11-23'),
      });
      expect(otherWeek.body.code).toBe('WEEK_OUT_OF_RANGE');
    });
  });

  describe('manager', () => {
    it('lists active couriers with their week, unregistered ones and totals per shift', async () => {
      const locked = await createAuthUser({
        phone: '0900000973',
        role: 'COURIER',
        isActive: false,
      });
      await createAuthUser({ phone: '0900000974', role: 'COURIER' });
      await courier('PUT', '/me/schedule', {
        weekStart: NEXT,
        baseVersion: null,
        days: week(NEXT, (index) =>
          index === 0 ? { morning: true, afternoon: true, note: 'Đi sớm' } : index === 1 ? { afternoon: true } : {},
        ),
      });
      const list = await admin('GET', `/schedules?week=${NEXT}`);
      expect(list.status).toBe(200);
      expect(list.body.weekStart).toBe(NEXT);
      const ids = list.body.couriers.map((row: { id: string }) => row.id);
      expect(ids).toContain(courierId);
      expect(ids).not.toContain(locked);
      const mine = list.body.couriers.find((row: { id: string }) => row.id === courierId);
      expect(mine.submittedAt).toEqual(expect.any(String));
      expect(mine.days[0]).toEqual({
        date: NEXT,
        morning: true,
        afternoon: true,
        note: 'Đi sớm',
        orders: { morning: [], afternoon: [] },
      });
      const other = list.body.couriers.find((row: { id: string }) => row.id !== courierId);
      expect(other.submittedAt).toBeNull();
      expect(other.days.every((day: Day) => !day.morning && !day.afternoon)).toBe(true);
      expect(list.body.totals[0]).toEqual({
        date: NEXT,
        morning: 1,
        afternoon: 1,
      });
      expect(list.body.totals[1]).toEqual({
        date: '2026-11-17',
        morning: 0,
        afternoon: 1,
      });
      expect((await admin('GET', '/schedules?week=2026-11-17')).status).toBe(400);
      // Quản lý xem được mọi tuần.
      expect((await admin('GET', '/schedules?week=2026-12-07')).status).toBe(200);
    });

    it('edits a locked day, records who edited, creates the week if needed', async () => {
      const edited = await admin('PUT', `/schedules/${courierId}/days/2026-11-12`, {
        morning: true,
        afternoon: false,
        note: 'Quản lý thêm',
      });
      expect(edited.status).toBe(200);
      expect(edited.body.weekStart).toBe(THIS);
      const row = edited.body.couriers.find((item: { id: string }) => item.id === courierId);
      expect(row.days[3]).toMatchObject({
        morning: true,
        note: 'Quản lý thêm',
      });
      expect(row.submittedAt).toEqual(expect.any(String));
      const stored = await pool.query('SELECT updated_by_id FROM work_days WHERE user_id = $1', [courierId]);
      expect(stored.rows[0].updated_by_id).toBe(adminId);
      const weekRow = await pool.query('SELECT submitted_by_id FROM work_weeks WHERE user_id = $1', [courierId]);
      expect(weekRow.rows[0].submitted_by_id).toBe(adminId);
      expect((await pool.query('SELECT 1 FROM work_day_changes WHERE actor_id = $1', [adminId])).rowCount).toBe(1);
    });

    it('a manager change queues one SCHEDULE_CHANGED for the courier; own changes and no-ops do not', async () => {
      const changes = async () =>
        (
          await pool.query<{ body: string; data: { route: string } }>(
            "SELECT body, data FROM notifications WHERE recipient_id = $1 AND kind = 'SCHEDULE_CHANGED' ORDER BY created_at",
            [courierId],
          )
        ).rows;
      await courier('PUT', '/me/schedule', { weekStart: NEXT, baseVersion: null, days: week(NEXT) });
      expect(await changes()).toEqual([]);

      const day = { morning: true, afternoon: false, note: '' };
      expect((await admin('PUT', `/schedules/${courierId}/days/2026-11-18`, day)).status).toBe(200);
      expect((await admin('PUT', `/schedules/${courierId}/days/2026-11-18`, day)).status).toBe(200);
      expect(await changes()).toEqual([
        { body: 'Quản lý sửa lịch ngày 18/11', data: { route: `schedule?week=${NEXT}`, week: NEXT } },
      ]);

      expect((await admin('POST', `/schedules/${courierId}/fill`, { weekStart: NEXT })).status).toBe(200);
      expect((await admin('POST', `/schedules/${courierId}/fill`, { weekStart: NEXT })).status).toBe(200);
      expect((await changes()).map((row) => row.body)).toEqual([
        'Quản lý sửa lịch ngày 18/11',
        'Quản lý điền lịch tuần 16/11–22/11',
      ]);
    });

    it('cannot drop a shift with held orders; unknown courier is 404', async () => {
      await admin('PUT', `/schedules/${courierId}/days/2026-11-18`, {
        morning: false,
        afternoon: true,
        note: '',
      });
      const code = await heldOrder('2026-11-18', '16:00');
      const drop = await admin('PUT', `/schedules/${courierId}/days/2026-11-18`, {
        morning: true,
        afternoon: false,
        note: '',
      });
      expect(drop.status).toBe(409);
      expect(drop.body).toMatchObject({
        code: 'SHIFT_HAS_ORDERS',
        shifts: [{ date: '2026-11-18', shift: 'AFTERNOON', orders: [code] }],
      });
      expect(
        (
          await admin('PUT', `/schedules/${adminId}/days/2026-11-18`, {
            morning: true,
            afternoon: true,
            note: '',
          })
        ).status,
      ).toBe(404);
      expect(
        (
          await admin('PUT', `/schedules/${courierId}/days/2026-11-1`, {
            morning: true,
            afternoon: true,
            note: '',
          })
        ).status,
      ).toBe(400);
    });

    it('fill turns on both shifts for all 7 days and keeps notes', async () => {
      await admin('PUT', `/schedules/${courierId}/days/2026-11-19`, {
        morning: false,
        afternoon: false,
        note: 'Nhớ mang áo',
      });
      const filled = await admin('POST', `/schedules/${courierId}/fill`, {
        weekStart: NEXT,
      });
      expect(filled.status).toBe(200);
      const row = filled.body.couriers.find((item: { id: string }) => item.id === courierId);
      expect(row.days.every((day: Day) => day.morning && day.afternoon)).toBe(true);
      expect(row.days[3].note).toBe('Nhớ mang áo');
      expect(filled.body.totals.every((total: { morning: number }) => total.morning === 1)).toBe(true);
    });
  });
});
