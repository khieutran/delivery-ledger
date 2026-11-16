import { startServer } from './start-server';
import { clearAuthTestData, clearOrderTestData, createAuthUser, loginToken, TEST_PASSWORD } from './support/api';
import { insertOrders } from './support/orders';
import { testPool } from './support/db';
import { giveFullSchedule } from './support/schedules';

type Actor = 'anonymous' | 'courier' | 'admin';

interface Case {
  method: string;
  path: string;
  expected: Record<Actor, number>;
  body?: unknown;
}

// Bảng quyền FR-010. `:id` là nhân viên giao được tạo trong beforeEach.
const ORDER_INPUT = {
  customerName: 'chị Quyền',
  phones: ['0900000521'],
  district: 'Quận 1',
  address: '1 Đường Mẫu',
  ceremonyDate: '2026-11-20',
  packageName: 'Gói 1',
  priceVnd: 999000,
  source: 'MANUAL',
  items: [],
};

// `:package`, `:template`, `:order` được tạo trong beforeEach.
const MATRIX: Case[] = [
  {
    method: 'GET',
    path: '/health',
    expected: { anonymous: 200, courier: 200, admin: 200 },
  },
  {
    method: 'GET',
    path: '/me',
    expected: { anonymous: 401, courier: 200, admin: 200 },
  },
  {
    method: 'POST',
    path: '/auth/logout',
    expected: { anonymous: 401, courier: 204, admin: 204 },
  },
  {
    method: 'POST',
    path: '/me/password',
    body: { currentPassword: TEST_PASSWORD, newPassword: 'NewPass@123' },
    expected: { anonymous: 401, courier: 204, admin: 204 },
  },
  {
    method: 'GET',
    path: '/staff',
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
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
  {
    method: 'POST',
    path: '/staff/:id/lock',
    expected: { anonymous: 401, courier: 403, admin: 204 },
  },
  {
    method: 'POST',
    path: '/staff/:id/unlock',
    expected: { anonymous: 401, courier: 403, admin: 204 },
  },
  {
    method: 'POST',
    path: '/staff/:id/reset-password',
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
  {
    method: 'GET',
    path: '/packages',
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
  {
    method: 'POST',
    path: '/packages',
    body: { name: 'Gói Quyền', priceVnd: 1000 },
    expected: { anonymous: 401, courier: 403, admin: 201 },
  },
  {
    method: 'PATCH',
    path: '/packages/:package',
    body: { priceVnd: 2000 },
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
  {
    method: 'GET',
    path: '/templates',
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
  {
    method: 'POST',
    path: '/templates',
    body: { name: 'Mẫu Quyền' },
    expected: { anonymous: 401, courier: 403, admin: 201 },
  },
  {
    method: 'PATCH',
    path: '/templates/:template',
    body: { isActive: true },
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
  // specs/014 US1: lịch của chính nhân viên.
  {
    method: 'GET',
    path: '/me/schedule',
    expected: { anonymous: 401, courier: 200, admin: 403 },
  },
  {
    method: 'PUT',
    path: '/me/schedule',
    body: { weekStart: 'x', baseVersion: null, days: [] },
    expected: { anonymous: 401, courier: 400, admin: 403 },
  },
  // specs/014 US2: quản lý xem và sửa lịch; `:id` là nhân viên giao.
  {
    method: 'GET',
    path: '/schedules?week=2026-11-16',
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
  {
    method: 'PUT',
    path: '/schedules/:id/days/2026-11-18',
    body: { morning: true, afternoon: true, note: '' },
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
  {
    method: 'POST',
    path: '/schedules/:id/fill',
    body: { weekStart: '2026-11-16' },
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
  // specs/013 US3: thông báo không có nên 404; quyền vẫn được kiểm trước.
  {
    method: 'GET',
    path: '/announcements',
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
  {
    method: 'POST',
    path: '/announcements',
    body: { title: 'Thông báo quyền', body: 'Nội dung' },
    expected: { anonymous: 401, courier: 403, admin: 201 },
  },
  {
    method: 'PATCH',
    path: '/announcements/7c0ffee0-0000-4000-8000-000000000002',
    body: { title: 'Sửa' },
    expected: { anonymous: 401, courier: 403, admin: 404 },
  },
  {
    method: 'DELETE',
    path: '/announcements/7c0ffee0-0000-4000-8000-000000000002',
    expected: { anonymous: 401, courier: 403, admin: 404 },
  },
  {
    method: 'GET',
    path: '/me/announcements',
    expected: { anonymous: 401, courier: 200, admin: 403 },
  },
  {
    method: 'POST',
    path: '/me/announcements/7c0ffee0-0000-4000-8000-000000000002/read',
    expected: { anonymous: 401, courier: 404, admin: 403 },
  },
  // specs/013 US2: thân rỗng nên quản lý nhận 400, ảnh không có nên 404; quyền vẫn được kiểm trước.
  {
    method: 'POST',
    path: '/templates/:template/photos',
    body: {},
    expected: { anonymous: 401, courier: 403, admin: 400 },
  },
  {
    method: 'DELETE',
    path: '/templates/:template/photos/7c0ffee0-0000-4000-8000-000000000001',
    expected: { anonymous: 401, courier: 403, admin: 404 },
  },
  {
    method: 'GET',
    path: '/template-photos/7c0ffee0-0000-4000-8000-000000000001',
    expected: { anonymous: 401, courier: 404, admin: 404 },
  },
  {
    method: 'GET',
    path: '/me/catalog',
    expected: { anonymous: 401, courier: 200, admin: 403 },
  },
  {
    method: 'GET',
    path: '/me/templates/:template',
    expected: { anonymous: 401, courier: 200, admin: 403 },
  },
  {
    method: 'GET',
    path: '/orders',
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
  {
    method: 'GET',
    path: '/orders/:order',
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
  {
    method: 'POST',
    path: '/orders',
    body: ORDER_INPUT,
    expected: { anonymous: 401, courier: 403, admin: 201 },
  },
  {
    method: 'PATCH',
    path: '/orders/:order',
    body: { address: '2 Đường Mẫu' },
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
  {
    method: 'POST',
    path: '/orders/:order/cancel',
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
  {
    method: 'POST',
    path: '/orders/import/check',
    body: { rows: [{ phone: '0900000521', ceremonyDate: '2026-11-20' }] },
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
  {
    method: 'POST',
    path: '/orders/import',
    body: {
      fileName: 'quyen.xlsx',
      rowCount: 1,
      rows: [{ ...ORDER_INPUT, source: 'EXCEL' }],
    },
    expected: { anonymous: 401, courier: 403, admin: 201 },
  },
  {
    method: 'GET',
    path: '/orders/assignees?dates=2026-11-08',
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
  {
    method: 'POST',
    path: '/orders/assign',
    body: { orderIds: [':order'], assigneeId: ':id' },
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
  {
    method: 'POST',
    path: '/orders/unassign',
    body: { orderIds: [':mine'] },
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
  {
    method: 'GET',
    path: '/me/orders',
    expected: { anonymous: 401, courier: 200, admin: 403 },
  },
  {
    method: 'GET',
    path: '/me/orders/:mine',
    expected: { anonymous: 401, courier: 200, admin: 403 },
  },
  {
    method: 'POST',
    path: '/me/orders/:mine/contacts',
    body: {
      clientId: '7a1c1b2e-0d8a-4c7e-9a52-5d1f7c2b9e99',
      result: 'REACHED',
      phone: '0900000911',
      recordedAt: '2026-11-08T02:00:00.000Z',
    },
    expected: { anonymous: 401, courier: 201, admin: 403 },
  },
  {
    method: 'POST',
    path: '/me/orders/:mine/reject',
    body: { reason: 'Trùng giờ' },
    expected: { anonymous: 401, courier: 200, admin: 403 },
  },
  {
    method: 'POST',
    path: '/me/devices',
    body: { token: 'quyen-token', platform: 'ANDROID' },
    expected: { anonymous: 401, courier: 204, admin: 403 },
  },
  {
    method: 'DELETE',
    path: '/me/devices/quyen-token',
    expected: { anonymous: 401, courier: 204, admin: 403 },
  },
  // Lượt chạy (Phase 5): id lượt không tồn tại, nên vai trò được phép nhận 404 hoặc lỗi nghiệp vụ.
  {
    method: 'POST',
    path: '/me/runs',
    body: { id: '4c0ffee0-0000-4000-8000-000000000001', orderId: ':mine', startedAt: '2026-11-20T02:00:00.000Z' },
    expected: { anonymous: 401, courier: 409, admin: 403 },
  },
  {
    method: 'POST',
    path: '/me/runs/4c0ffee0-0000-4000-8000-000000000009/points',
    body: { points: [{ seq: 0, lat: 10.7, lng: 106.7, accuracy: 5, recordedAt: '2026-11-20T02:00:00.000Z' }] },
    expected: { anonymous: 401, courier: 404, admin: 403 },
  },
  {
    method: 'POST',
    path: '/me/runs/4c0ffee0-0000-4000-8000-000000000009/arrive',
    body: {
      arrivedAt: '2026-11-20T02:30:00.000Z',
      gpsMeters: 100,
      gpsState: 'OK',
      editedMeters: null,
      photo: { data: '/9j/2wAA/9k=', takenAt: '2026-11-20T02:30:00.000Z' },
    },
    expected: { anonymous: 401, courier: 404, admin: 403 },
  },
  {
    method: 'POST',
    path: '/me/runs/4c0ffee0-0000-4000-8000-000000000009/cancel',
    body: {},
    expected: { anonymous: 401, courier: 404, admin: 403 },
  },
  {
    method: 'PATCH',
    path: '/me/runs/4c0ffee0-0000-4000-8000-000000000009/km',
    body: { editedMeters: 100 },
    expected: { anonymous: 401, courier: 404, admin: 403 },
  },
  {
    method: 'PATCH',
    path: '/runs/4c0ffee0-0000-4000-8000-000000000009/km',
    body: { editedMeters: 100, reason: 'Theo sổ km' },
    expected: { anonymous: 401, courier: 403, admin: 404 },
  },
  {
    method: 'GET',
    path: '/runs/4c0ffee0-0000-4000-8000-000000000009/photo',
    expected: { anonymous: 401, courier: 404, admin: 404 },
  },
  {
    method: 'GET',
    path: '/settings',
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
  {
    method: 'PUT',
    path: '/settings',
    body: { name: 'Công ty Quyền', address: '1 Đường Mẫu', nearMinutes: 60 },
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
  {
    method: 'GET',
    path: '/me/route?day=2026-11-21',
    expected: { anonymous: 401, courier: 200, admin: 403 },
  },
  {
    method: 'POST',
    path: '/me/route/confirm',
    body: { day: '2026-11-21', orderIds: [] },
    expected: { anonymous: 401, courier: 200, admin: 403 },
  },
  {
    method: 'GET',
    path: '/routes?courierId=:id&day=2026-11-21',
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
  // Phase 6 (specs/011).
  {
    method: 'GET',
    path: '/me/payment-account',
    expected: { anonymous: 401, courier: 200, admin: 403 },
  },
  {
    method: 'POST',
    path: '/me/orders/:order/photos',
    body: {
      id: '6c0ffee0-0000-4000-8000-000000000001',
      kind: 'BEFORE',
      data: Buffer.from([0xff, 0xd8, 0xff, 0xdb, 0, 0xff, 0xd9]).toString('base64'),
      takenAt: '2026-11-20T02:00:00.000Z',
    },
    expected: { anonymous: 401, courier: 404, admin: 403 },
  },
  {
    method: 'POST',
    path: '/me/orders/:order/complete',
    body: { id: '6c0ffee0-0000-4000-8000-000000000002', completedAt: '2026-11-20T02:00:00.000Z', photoIds: [], method: 'NONE' },
    expected: { anonymous: 401, courier: 404, admin: 403 },
  },
  {
    method: 'GET',
    path: '/completion-photos/6c0ffee0-0000-4000-8000-000000000003',
    expected: { anonymous: 401, courier: 404, admin: 404 },
  },
  {
    method: 'GET',
    path: '/me/shift',
    expected: { anonymous: 401, courier: 200, admin: 403 },
  },
  {
    method: 'GET',
    path: '/me/shifts',
    expected: { anonymous: 401, courier: 200, admin: 403 },
  },
  {
    method: 'POST',
    path: '/me/shifts',
    body: { id: '6c0ffee0-0000-4000-8000-000000000004' },
    expected: { anonymous: 401, courier: 409, admin: 403 },
  },
  {
    method: 'GET',
    path: '/shifts',
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
  {
    method: 'POST',
    path: '/reconciliations/preview',
    body: { orderIds: [':order'] },
    expected: { anonymous: 401, courier: 403, admin: 400 },
  },
  {
    method: 'POST',
    path: '/reconciliations',
    body: { id: '6c0ffee0-0000-4000-8000-000000000005', orderIds: [':order'], receivedVnd: 0, transfersChecked: true },
    expected: { anonymous: 401, courier: 403, admin: 400 },
  },
  {
    method: 'GET',
    path: '/reconciliations',
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
  {
    method: 'GET',
    path: '/reconciliations/6c0ffee0-0000-4000-8000-000000000006',
    expected: { anonymous: 401, courier: 403, admin: 404 },
  },
  {
    method: 'GET',
    path: '/wage-rates',
    expected: { anonymous: 401, courier: 403, admin: 200 },
  },
  {
    method: 'POST',
    path: '/wage-rates',
    body: { firstOrderVnd: 120000, nextOrderVnd: 100000, freeMeters: 15000, perKmVnd: 5000, effectiveFrom: '2020-01-01' },
    expected: { anonymous: 401, courier: 403, admin: 400 },
  },  // Phase 012: thu nhập của nhân viên.
  {
    method: 'GET',
    path: '/me/income/day?day=2026-11-01',
    expected: { anonymous: 401, courier: 200, admin: 403 },
  },
  {
    method: 'GET',
    path: '/me/income/month?month=2026-11',
    expected: { anonymous: 401, courier: 200, admin: 403 },
  },
];

describe('permission matrix', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let courierId: string;
  const ids: Record<string, string> = {};

  beforeAll(async () => {
    server = await startServer();
  });
  afterAll(async () => {
    await clearOrderTestData();
    await server?.stop();
  });

  beforeEach(async () => {
    await clearAuthTestData();
    await clearOrderTestData();
    courierId = await createAuthUser({ phone: '0900000501', role: 'COURIER' });
    await giveFullSchedule(courierId);
    const adminId = await createAuthUser({
      phone: '0900000502',
      role: 'ADMIN',
    });
    const pool = testPool();
    try {
      ids.package = (
        await pool.query("INSERT INTO packages (name, price_vnd) VALUES ('Gói Có Sẵn', 999000) RETURNING id")
      ).rows[0].id;
      ids.template = (
        await pool.query("INSERT INTO ceremony_templates (name) VALUES ('Mẫu Có Sẵn') RETURNING id")
      ).rows[0].id;
    } finally {
      await pool.end();
    }
    [ids.order, ids.mine] = await insertOrders(adminId, [{ name: 'chị Có Sẵn' }, { name: 'chị Đã Chia' }]);
    const assignPool = testPool();
    try {
      await assignPool.query("UPDATE orders SET status = 'ASSIGNED', assignee_id = $1 WHERE id = $2", [
        courierId,
        ids.mine,
      ]);
    } finally {
      await assignPool.end();
    }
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
    const fill = (text: string) =>
      text
        .replaceAll(':id', courierId)
        .replaceAll(':package', ids.package)
        .replaceAll(':template', ids.template)
        .replaceAll(':order', ids.order)
        .replaceAll(':mine', ids.mine);
    const url = fill(path);
    const response = await fetch(`${server.url}${url}`, {
      method,
      headers: {
        ...(token ? { authorization: `Bearer ${token}` } : {}),
        ...(body ? { 'content-type': 'application/json' } : {}),
      },
      body: body ? fill(JSON.stringify(body)) : undefined,
    });
    expect(response.status).toBe(status);
  });

  it('does not leak staff data to a courier', async () => {
    const token = await tokenFor('courier');
    const response = await fetch(`${server.url}/staff`, {
      headers: { authorization: `Bearer ${token}` },
    });
    expect(await response.json()).toEqual({
      code: 'FORBIDDEN',
      message: expect.any(String),
    });
  });

  it.each(['not-a-token', 'Bearer', 'Basic abc'])('rejects authorization header %j', async (header) => {
    const response = await fetch(`${server.url}/me`, {
      headers: { authorization: header },
    });
    expect(response.status).toBe(401);
  });
});
