import { Pool } from 'pg';

export type ClientApp = 'ADMIN_WEB' | 'COURIER_APP';

export async function clearAuthTestData(): Promise<void> {
  const url = process.env.TEST_DATABASE_URL;
  if (!url) throw new Error('TEST_DATABASE_URL is required for auth integration tests');
  const pool = new Pool({ connectionString: url });
  try {
    const existing = await pool.query<{ name: string }>(
      "SELECT name FROM (VALUES ('security_events'), ('sessions'), ('users')) AS tables(name) " +
      "WHERE to_regclass('public.' || name) IS NOT NULL",
    );
    if (existing.rows.length > 0) {
      await pool.query(`TRUNCATE TABLE ${existing.rows.map((row) => row.name).join(', ')} CASCADE`);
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
