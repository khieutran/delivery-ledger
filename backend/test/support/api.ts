import { hashPassword } from '../../src/auth/password';
import { testPool } from './db';

export type ClientApp = 'ADMIN_WEB' | 'COURIER_APP';

export async function clearAuthTestData(): Promise<void> {
  const url = process.env.TEST_DATABASE_URL;
  if (!url) throw new Error('TEST_DATABASE_URL is required for auth integration tests');
  const pool = testPool(url);
  try {
    const existing = await pool.query<{ name: string }>(
      "SELECT name FROM (VALUES ('security_events'), ('sessions'), ('users')) AS tables(name) " +
      "WHERE to_regclass('public.' || name) IS NOT NULL",
    );
    if (existing.rows.length > 0) {
      await pool.query(`TRUNCATE TABLE ${existing.rows.map((row) => row.name).join(', ')} CASCADE`);
    }
    // Lịch làm việc xóa theo users (CASCADE); bảng nhắc không trỏ tới ai nên xóa riêng (Phase 8).
    if ((await pool.query("SELECT to_regclass('public.schedule_reminders') AS t")).rows[0].t) {
      await pool.query('TRUNCATE TABLE schedule_reminders');
    }
    // TRUNCATE users CASCADE cũng xóa dòng cài đặt duy nhất (trỏ tới người sửa); dựng lại như sau migrate.
    if ((await pool.query("SELECT to_regclass('public.company_settings') AS t")).rows[0].t) {
      await pool.query('INSERT INTO company_settings (id) VALUES (1) ON CONFLICT (id) DO NOTHING');
    }
    // Bảng giá công trỏ tới người tạo nên cũng bị xóa; dựng lại dòng mặc định của migration (Phase 6).
    if ((await pool.query("SELECT to_regclass('public.wage_rates') AS t")).rows[0].t) {
      await pool.query(
        `INSERT INTO wage_rates (first_order_vnd, next_order_vnd, free_meters, per_km_vnd, effective_from)
         SELECT 120000, 100000, 15000, 5000, DATE '2026-01-01'
         WHERE NOT EXISTS (SELECT 1 FROM wage_rates WHERE created_by_id IS NULL)`,
      );
    }
  } finally {
    await pool.end();
  }
}

export async function login(
  baseUrl: string,
  phone: string,
  password: string,
  app: ClientApp,
): Promise<Response> {
  return fetch(`${baseUrl}/auth/login`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ phone, password, app }),
  });
}

export const TEST_PASSWORD = 'Example@123';

export interface TestUserOptions {
  phone: string;
  role: 'ADMIN' | 'COURIER';
  fullName?: string;
  password?: string;
  isActive?: boolean;
  mustChangePassword?: boolean;
}

export async function createAuthUser(options: TestUserOptions): Promise<string> {
  const url = process.env.TEST_DATABASE_URL;
  if (!url) throw new Error('TEST_DATABASE_URL is required for auth integration tests');
  const pool = testPool(url);
  try {
    const result = await pool.query<{ id: string }>(
      `INSERT INTO users (full_name, phone, role, password_hash, is_active, must_change_password)
       VALUES ($1, $2, $3, $4, $5, $6) RETURNING id`,
      [
        options.fullName ?? 'Người Mẫu',
        options.phone,
        options.role,
        await hashPassword(options.password ?? TEST_PASSWORD),
        options.isActive ?? true,
        options.mustChangePassword ?? false,
      ],
    );
    return result.rows[0].id;
  } finally {
    await pool.end();
  }
}

export async function loginToken(
  baseUrl: string,
  phone: string,
  app: ClientApp,
  password = TEST_PASSWORD,
): Promise<string> {
  const response = await login(baseUrl, phone, password, app);
  if (response.status !== 200) throw new Error(`Login failed with ${response.status}`);
  return ((await response.json()) as { token: string }).token;
}

/** Xóa dữ liệu đơn hàng và danh mục giữa các test. */
export async function clearOrderTestData(): Promise<void> {
  const url = process.env.TEST_DATABASE_URL;
  if (!url) throw new Error('TEST_DATABASE_URL is required for order integration tests');
  const pool = testPool(url);
  try {
    await pool.query(
      'TRUNCATE TABLE notifications, order_events, order_items, orders, order_imports, customers, ' +
        'ceremony_templates, packages, shifts, reconciliations CASCADE',
    );
  } finally {
    await pool.end();
  }
}

/** Gọi API bằng token của một người dùng. */
export function apiCaller(baseUrl: string, token: () => string) {
  return async (method: string, path: string, body?: unknown) => {
    const response = await fetch(`${baseUrl}${path}`, {
      method,
      headers: { authorization: `Bearer ${token()}`, 'content-type': 'application/json' },
      body: body === undefined ? undefined : JSON.stringify(body),
    });
    const text = await response.text();
    // Test đọc nhiều dạng body khác nhau, kiểu chặt được kiểm bằng expect.
    // eslint-disable-next-line @typescript-eslint/no-explicit-any
    return { status: response.status, body: text ? (JSON.parse(text) as any) : null };
  };
}

/**
 * Thời gian nhanh nhất (ms) của [runs] lần chạy [action]. Dùng cho test giới hạn thời gian để không đỏ
 * vì máy đang bận việc khác (máy ảo, build) mà vẫn giữ đúng yêu cầu tốc độ.
 */
export async function fastestMs(runs: number, action: (attempt: number) => Promise<void>): Promise<number> {
  let best = Number.POSITIVE_INFINITY;
  for (let attempt = 0; attempt < runs; attempt++) {
    const started = performance.now();
    await action(attempt);
    best = Math.min(best, performance.now() - started);
  }
  return best;
}
