import type { PoolClient } from 'pg';
import { testPool } from './support/db';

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

async function admin(client: PoolClient): Promise<string> {
  const result = await client.query<{ id: string }>(
    "INSERT INTO users (full_name, phone, role) VALUES ('Quản Lý Mẫu', '0900000901', 'ADMIN') RETURNING id",
  );
  return result.rows[0].id;
}

async function customer(client: PoolClient): Promise<string> {
  const result = await client.query<{ id: string }>(
    "INSERT INTO customers (name, phones) VALUES ('chị Mẫu', ARRAY['0900000911']) RETURNING id",
  );
  return result.rows[0].id;
}

async function insertOrder(
  client: PoolClient,
  overrides: Partial<Record<'price_vnd' | 'deposit_vnd', number>> = {},
): Promise<{ id: string; number: number }> {
  const values = { price_vnd: 1990000, deposit_vnd: 500000, ...overrides };
  const result = await client.query<{ id: string; number: number }>(
    `INSERT INTO orders (customer_id, customer_name, phones, district, address, ceremony_date,
       package_name, price_vnd, deposit_vnd, source, status, created_by_id)
     VALUES ($1, 'chị Mẫu', ARRAY['0900000911'], 'Quận 1', '12 Đường Mẫu', '2026-11-08',
       'Gói 2', $2, $3, 'MANUAL', 'NEW', $4) RETURNING id, number`,
    [await customer(client), values.price_vnd, values.deposit_vnd, await admin(client)],
  );
  return result.rows[0];
}

afterAll(async () => pool.end());

describe('order intake database constraints', () => {
  it('gives each order an increasing unique number', async () => {
    await inTransaction(async (client) => {
      const first = await insertOrder(client);
      const second = await client
        .query<{ number: number }>(
          `INSERT INTO orders (customer_id, customer_name, phones, district, address, ceremony_date,
             package_name, price_vnd, deposit_vnd, source, status, created_by_id)
           SELECT customer_id, customer_name, phones, district, address, ceremony_date, package_name,
             price_vnd, deposit_vnd, source, status, created_by_id FROM orders WHERE id = $1
           RETURNING number`,
          [first.id],
        )
        .then((result) => result.rows[0]);
      expect(second.number).toBeGreaterThan(first.number);
    });
  });

  it('rejects a negative price', async () => {
    await inTransaction(async (client) => {
      await expect(insertOrder(client, { price_vnd: -1, deposit_vnd: 0 })).rejects.toMatchObject({ code: '23514' });
    });
  });

  it('rejects a deposit larger than the price', async () => {
    await inTransaction(async (client) => {
      await expect(insertOrder(client, { price_vnd: 100000, deposit_vnd: 200000 })).rejects.toMatchObject({
        code: '23514',
      });
    });
  });

  it('requires at least one customer phone', async () => {
    await inTransaction(async (client) => {
      await expect(
        client.query("INSERT INTO customers (name, phones) VALUES ('chị Mẫu', ARRAY[]::text[])"),
      ).rejects.toMatchObject({ code: '23514' });
    });
  });

  it('rejects a duplicate package name and a negative package price', async () => {
    await inTransaction(async (client) => {
      await client.query("INSERT INTO packages (name, price_vnd) VALUES ('Gói Kiểm Tra Ràng Buộc', 999000)");
      await expect(
        client.query("INSERT INTO packages (name, price_vnd) VALUES ('Gói Kiểm Tra Ràng Buộc', 1000)"),
      ).rejects.toMatchObject({ code: '23505' });
    });
    await inTransaction(async (client) => {
      await expect(
        client.query("INSERT INTO packages (name, price_vnd) VALUES ('Gói Kiểm Tra Âm', -1)"),
      ).rejects.toMatchObject({ code: '23514' });
    });
  });

  it('requires item quantity of at least one', async () => {
    await inTransaction(async (client) => {
      const template = await client.query<{ id: string }>(
        "INSERT INTO ceremony_templates (name) VALUES ('Mẫu Kiểm Tra Ràng Buộc') RETURNING id",
      );
      await expect(
        client.query(
          "INSERT INTO template_items (template_id, position, name, unit, quantity) VALUES ($1, 1, 'Xôi', 'dĩa', 0)",
          [template.rows[0].id],
        ),
      ).rejects.toMatchObject({ code: '23514' });
    });
  });
});
