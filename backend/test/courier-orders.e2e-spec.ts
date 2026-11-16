import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, loginToken } from './support/api';
import { insertOrders } from './support/orders';
import { testPool } from './support/db';
import { giveFullSchedule } from './support/schedules';

const pool = testPool();
const ADMIN_PHONE = '0900000981';
const A_PHONE = '0900000982';
const B_PHONE = '0900000983';
const UUID_A = '7a1c1b2e-0d8a-4c7e-9a52-5d1f7c2b9e01';

function today(offsetDays = 0): string {
  // Ngày nghiệp vụ theo giờ Việt Nam.
  const now = new Date(Date.now() + 7 * 3600_000 + offsetDays * 86400_000);
  return now.toISOString().slice(0, 10);
}

describe('courier reads and works on assigned orders', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let adminToken = '';
  let aToken = '';
  let bToken = '';
  let adminId = '';
  let courierA = '';
  let courierB = '';
  const admin = () => apiCaller(server.url, () => adminToken);
  const a = () => apiCaller(server.url, () => aToken);
  const b = () => apiCaller(server.url, () => bToken);

  beforeAll(async () => {
    server = await startServer();
  });
  afterAll(async () => {
    await clearOrderTestData();
    await server?.stop();
    await pool.end();
  });
  beforeEach(async () => {
    await clearOrderTestData();
    await clearAuthTestData();
    adminId = await createAuthUser({ phone: ADMIN_PHONE, role: 'ADMIN' });
    courierA = await createAuthUser({ phone: A_PHONE, role: 'COURIER' });
    await giveFullSchedule(courierA);
    courierB = await createAuthUser({ phone: B_PHONE, role: 'COURIER' });
    await giveFullSchedule(courierB);
    adminToken = await loginToken(server.url, ADMIN_PHONE, 'ADMIN_WEB');
    aToken = await loginToken(server.url, A_PHONE, 'COURIER_APP');
    bToken = await loginToken(server.url, B_PHONE, 'COURIER_APP');
  });

  async function assign(ids: string[], to: string): Promise<void> {
    expect((await admin()('POST', '/orders/assign', { orderIds: ids, assigneeId: to })).status).toBe(200);
  }

  describe('reading', () => {
    it('lists only my held orders in the date range, with items, contacts and the amount to collect', async () => {
      const [mine, contacted, late, other, cancelled, unassigned] = await insertOrders(adminId, [
        { name: 'của A', date: today(1) },
        { name: 'đã gọi', date: today(2) },
        { name: 'xa quá', date: today(40) },
        { name: 'của B', date: today(1) },
        { name: 'đã hủy', date: today(1) },
        { name: 'chưa chia', date: today(1) },
      ]);
      await pool.query(
        "INSERT INTO order_items (order_id, position, name, unit, quantity) VALUES ($1, 0, 'Gà luộc', 'con', 1)",
        [mine],
      );
      await assign([mine, contacted, late, cancelled], courierA);
      await assign([other], courierB);
      await admin()('POST', `/orders/${cancelled}/cancel`);
      await a()('POST', `/me/orders/${contacted}/contacts`, {
        clientId: UUID_A,
        result: 'REACHED',
        phone: '0900000911',
        recordedAt: '2026-11-08T02:00:00.000Z',
      });
      void unassigned;

      const response = await a()('GET', '/me/orders');

      expect(response.status).toBe(200);
      expect(typeof response.body.serverTime).toBe('string');
      expect(response.body.items.map((order: { customerName: string }) => order.customerName)).toEqual([
        'của A',
        'đã gọi',
      ]);
      const [first, second] = response.body.items;
      expect(first).toEqual({
        id: mine,
        code: expect.stringMatching(/^DH\d{6}$/),
        status: 'ASSIGNED',
        customerName: 'của A',
        phones: ['0900000911'],
        district: 'Quận 1',
        address: '12 Đường Mẫu',
        ceremonyDate: today(1),
        ceremonyTime: '09:00',
        packageName: 'Gói 2',
        templateName: '',
        // Mở nhanh gói và mẫu từ chi tiết đơn (specs/013 US2, US4); đơn không gắn thì null.
        packageId: null,
        templateId: null,
        // Đơn không có gói: không có nhãn so sánh (specs/013 FR-004).
        items: [{ name: 'Gà luộc', unit: 'con', quantity: 1, note: '', change: null }],
        itemDiff: null,
        // Phase 6: nhân viên thu tiền nên thấy giá và còn phải thu (specs/011 US1 kịch bản 4).
        priceVnd: 1990000,
        depositVnd: 0,
        dueVnd: 1990000,
        gifts: '',
        note: '',
        failedContactCount: 0,
        contacts: [],
        run: null,
        completion: null,
        wage: null,
      });
      expect(second.status).toBe('CONTACTED');
      expect(second.contacts).toEqual([
        { id: expect.any(String), result: 'REACHED', phone: '0900000911', note: '', recordedAt: '2026-11-08T02:00:00.000Z' },
      ]);

      const wide = await a()('GET', `/me/orders?from=${today()}&to=${today(45)}`);
      expect(wide.body.items).toHaveLength(3);
      expect((await a()('GET', '/me/orders?from=hom-nay')).status).toBe(400);
    });

    it('opens one of my orders; others, unassigned or moved orders look missing', async () => {
      const [mine, others, fresh, moved] = await insertOrders(adminId, [{}, {}, {}, {}]);
      await assign([mine, moved], courierA);
      await assign([others], courierB);
      await assign([moved], courierB);

      expect((await a()('GET', `/me/orders/${mine}`)).body.id).toBe(mine);
      for (const id of [others, fresh, moved, 'khong-phai-id']) {
        const response = await a()('GET', `/me/orders/${id}`);
        expect(response.status).toBe(404);
        expect(response.body.code).toBe('ORDER_NOT_FOUND');
      }
      void b;
    });

    it('keeps orders that are on the way or arrived among my held orders', async () => {
      const [onTheWay, arrived] = await insertOrders(adminId, [
        { name: 'đang tới', date: today(1) },
        { name: 'đã tới', date: today(1) },
      ]);
      await assign([onTheWay, arrived], courierA);
      await pool.query("UPDATE orders SET status = 'ON_THE_WAY' WHERE id = $1", [onTheWay]);
      await pool.query("UPDATE orders SET status = 'ARRIVED' WHERE id = $1", [arrived]);

      const list = (await a()('GET', '/me/orders')).body.items as { id: string; status: string }[];
      expect(list.map((item) => [item.id, item.status]).sort()).toEqual(
        [
          [onTheWay, 'ON_THE_WAY'],
          [arrived, 'ARRIVED'],
        ].sort(),
      );
      expect((await a()('GET', `/me/orders/${arrived}`)).body.status).toBe('ARRIVED');
    });
  });

  describe('contacts', () => {
    const contact = (overrides: Record<string, unknown> = {}) => ({
      clientId: UUID_A,
      result: 'NOT_REACHED',
      phone: '0900000911',
      note: 'Không nghe máy',
      recordedAt: '2026-11-08T03:15:00.000Z',
      ...overrides,
    });

    async function row(id: string) {
      const result = await pool.query<{ status: string; failed_contact_count: number }>(
        'SELECT status, failed_contact_count FROM orders WHERE id = $1',
        [id],
      );
      return result.rows[0];
    }

    it('counts a failed call, then moves to CONTACTED on success', async () => {
      const [id] = await insertOrders(adminId, [{ date: today(1) }]);
      await assign([id], courierA);

      const at = (minutes: number) => new Date(Date.now() + minutes * 60_000).toISOString();
      const firstAt = at(1);
      const failed = await a()('POST', `/me/orders/${id}/contacts`, contact({ recordedAt: firstAt }));
      expect(failed.status).toBe(201);
      expect(failed.body).toEqual({
        id: expect.any(String),
        result: 'NOT_REACHED',
        phone: '0900000911',
        note: 'Không nghe máy',
        recordedAt: firstAt,
      });
      expect(await row(id)).toEqual({ status: 'ASSIGNED', failed_contact_count: 1 });

      const reached = await a()('POST', `/me/orders/${id}/contacts`, contact({
        clientId: '7a1c1b2e-0d8a-4c7e-9a52-5d1f7c2b9e02',
        result: 'REACHED',
        note: '',
        recordedAt: at(2),
      }));
      expect(reached.status).toBe(201);
      expect(await row(id)).toEqual({ status: 'CONTACTED', failed_contact_count: 1 });

      const again = await a()('POST', `/me/orders/${id}/contacts`, contact({
        clientId: '7a1c1b2e-0d8a-4c7e-9a52-5d1f7c2b9e03',
        result: 'NOT_REACHED',
        recordedAt: at(3),
      }));
      expect(again.status).toBe(201);
      expect(await row(id)).toEqual({ status: 'CONTACTED', failed_contact_count: 2 });

      const history = (await admin()('GET', `/orders/${id}`)).body.events.map((event: { type: string }) => event.type);
      expect(history).toEqual(['CONTACT_FAILED', 'CONTACT_SUCCEEDED', 'CONTACT_FAILED', 'ASSIGNED']);
    });

    it('stores a resent contact only once', async () => {
      const [id] = await insertOrders(adminId, [{}]);
      await assign([id], courierA);

      const first = await a()('POST', `/me/orders/${id}/contacts`, contact());
      const second = await a()('POST', `/me/orders/${id}/contacts`, contact());

      expect(second.status).toBe(200);
      expect(second.body).toEqual(first.body);
      expect(await row(id)).toEqual({ status: 'ASSIGNED', failed_contact_count: 1 });
    });

    it('rejects bad input, cancelled orders and orders of someone else', async () => {
      const [id, other] = await insertOrders(adminId, [{}, {}]);
      await assign([id], courierA);
      await assign([other], courierB);

      for (const bad of [
        contact({ clientId: 'x' }),
        contact({ result: 'MAYBE' }),
        contact({ note: 'a'.repeat(501) }),
        contact({ recordedAt: 'hôm qua' }),
        contact({ phone: '' }),
      ]) {
        expect((await a()('POST', `/me/orders/${id}/contacts`, bad)).status).toBe(400);
      }
      expect((await a()('POST', `/me/orders/${other}/contacts`, contact())).status).toBe(404);

      await admin()('POST', `/orders/${id}/cancel`);
      // Đơn vừa bị hủy khi đang trong tay mình: báo rõ là đã hủy để app bỏ bản ghi chờ gửi.
      const cancelled = await a()('POST', `/me/orders/${id}/contacts`, contact());
      expect(cancelled.status).toBe(409);
      expect(cancelled.body.code).toBe('ORDER_CANCELLED');
      expect((await b()('POST', `/me/orders/${id}/contacts`, contact())).status).toBe(404);
    });
  });
});
