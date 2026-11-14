import type { PoolClient } from 'pg';
import { testPool } from './support/db';

// Lược đồ Phase 9 (specs/013-company-info/data-model.md).
const testDatabaseUrl = process.env.TEST_DATABASE_URL;
if (!testDatabaseUrl) throw new Error('TEST_DATABASE_URL is required for PostgreSQL integration tests');
const pool = testPool(testDatabaseUrl);

async function inTransaction(run: (client: PoolClient) => Promise<void>): Promise<void> {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    await run(client);
  } finally {
    await client.query('ROLLBACK');
    client.release();
  }
}

async function columnDefault(table: string, column: string) {
  const result = await pool.query<{ column_default: string | null; is_nullable: string; data_type: string }>(
    `SELECT column_default, is_nullable, data_type FROM information_schema.columns
     WHERE table_schema = 'public' AND table_name = $1 AND column_name = $2`,
    [table, column],
  );
  return result.rows[0];
}

async function admin(client: PoolClient): Promise<string> {
  const result = await client.query<{ id: string }>(
    "INSERT INTO users (full_name, phone, role) VALUES ('Quản Lý Mẫu', '0900000951', 'ADMIN') RETURNING id",
  );
  return result.rows[0].id;
}

afterAll(async () => pool.end());

describe('Phase 9 schema', () => {
  it('has the new tables', async () => {
    const result = await pool.query<{ table_name: string }>(
      `SELECT table_name FROM information_schema.tables WHERE table_schema = 'public'
       AND table_name IN ('package_items', 'template_photos', 'announcements', 'announcement_reads')`,
    );
    expect(result.rows.map((row) => row.table_name).sort()).toEqual([
      'announcement_reads',
      'announcements',
      'package_items',
      'template_photos',
    ]);
  });

  it('adds steps, standard_items and phone with the right defaults', async () => {
    // Cột mảng theo cách Prisma sinh (cho phép null, mặc định mảng rỗng), như orders.phones.
    const steps = await columnDefault('ceremony_templates', 'steps');
    expect(steps).toMatchObject({ data_type: 'ARRAY' });
    expect(steps.column_default).toContain('ARRAY[]');

    expect(await columnDefault('orders', 'standard_items')).toMatchObject({ is_nullable: 'YES', data_type: 'jsonb' });

    const phone = await columnDefault('company_settings', 'phone');
    expect(phone).toMatchObject({ is_nullable: 'NO', data_type: 'text' });
    expect(phone.column_default).toContain("''");
  });

  it('drops template_items: goods moved to package standards (specs/013 R1)', async () => {
    const result = await pool.query("SELECT to_regclass('public.template_items') AS t");
    expect(result.rows[0].t).toBeNull();
  });

  it('adds ANNOUNCEMENT to notification_kind', async () => {
    const result = await pool.query<{ value: string }>(
      "SELECT unnest(enum_range(NULL::notification_kind))::text AS value",
    );
    expect(result.rows.map((row) => row.value)).toContain('ANNOUNCEMENT');
  });

  it('keeps one read row per announcement and user', async () => {
    await inTransaction(async (client) => {
      const userId = await admin(client);
      const announcement = await client.query<{ id: string }>(
        "INSERT INTO announcements (title, body, created_by_id) VALUES ('Tiêu đề', 'Nội dung', $1) RETURNING id",
        [userId],
      );
      const id = announcement.rows[0].id;
      await client.query('INSERT INTO announcement_reads (announcement_id, user_id) VALUES ($1, $2)', [id, userId]);
      await expect(
        client.query('INSERT INTO announcement_reads (announcement_id, user_id) VALUES ($1, $2)', [id, userId]),
      ).rejects.toThrow(/duplicate key/);
    });
  });

  it('deletes package items with the package and photos with the template', async () => {
    await inTransaction(async (client) => {
      const pkg = await client.query<{ id: string }>(
        "INSERT INTO packages (name, price_vnd) VALUES ('Gói Lược Đồ', 1000000) RETURNING id",
      );
      await client.query(
        "INSERT INTO package_items (package_id, position, name, unit, quantity) VALUES ($1, 0, 'Trái cây', 'mâm', 1)",
        [pkg.rows[0].id],
      );
      const template = await client.query<{ id: string }>(
        "INSERT INTO ceremony_templates (name) VALUES ('Mẫu Lược Đồ') RETURNING id",
      );
      await client.query(
        `INSERT INTO template_photos (template_id, position, file_name, content_type, size_bytes)
         VALUES ($1, 0, 'a.jpg', 'image/jpeg', 10)`,
        [template.rows[0].id],
      );

      await client.query('DELETE FROM packages WHERE id = $1', [pkg.rows[0].id]);
      await client.query('DELETE FROM ceremony_templates WHERE id = $1', [template.rows[0].id]);
      const left = await client.query<{ items: string; photos: string }>(
        `SELECT (SELECT count(*) FROM package_items WHERE package_id = $1) AS items,
                (SELECT count(*) FROM template_photos WHERE template_id = $2) AS photos`,
        [pkg.rows[0].id, template.rows[0].id],
      );
      expect(left.rows[0]).toEqual({ items: '0', photos: '0' });
    });
  });
});
