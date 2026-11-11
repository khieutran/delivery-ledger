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

async function user(client: PoolClient, phone: string, role: 'ADMIN' | 'COURIER'): Promise<string> {
  const result = await client.query<{ id: string }>(
    'INSERT INTO users (full_name, phone, role) VALUES ($1, $2, $3) RETURNING id',
    [`Người ${phone}`, phone, role],
  );
  return result.rows[0].id;
}

async function order(client: PoolClient, status: string, assigneeId: string | null): Promise<string> {
  const admin = await user(client, `09009${Math.floor(Math.random() * 90000 + 10000)}`, 'ADMIN');
  const customer = await client.query<{ id: string }>(
    "INSERT INTO customers (name, phones) VALUES ('chị Mẫu', ARRAY['0900000911']) RETURNING id",
  );
  const result = await client.query<{ id: string }>(
    `INSERT INTO orders (customer_id, customer_name, phones, district, address, ceremony_date,
       package_name, price_vnd, source, status, created_by_id, assignee_id)
     VALUES ($1, 'chị Mẫu', ARRAY['0900000911'], 'Quận 1', '12 Đường Mẫu', '2026-11-12',
       'Gói 2', 1990000, 'MANUAL', $2, $3, $4) RETURNING id`,
    [customer.rows[0].id, status, admin, assigneeId],
  );
  return result.rows[0].id;
}

afterAll(async () => pool.end());

describe('order assignment database constraints', () => {
  it('has the new order statuses in order', async () => {
    const result = await pool.query<{ value: string }>('SELECT unnest(enum_range(NULL::order_status))::text AS value');
    expect(result.rows.map((row) => row.value)).toEqual(['NEW', 'ASSIGNED', 'CONTACTED', 'ON_THE_WAY', 'ARRIVED', 'COMPLETED', 'CANCELLED']);
  });

  it('keeps NEW orders without an assignee', async () => {
    await inTransaction(async (client) => {
      const courier = await user(client, '0900000921', 'COURIER');
      await expect(order(client, 'NEW', courier)).rejects.toMatchObject({ code: '23514' });
    });
  });

  it('requires an assignee for ASSIGNED and CONTACTED orders', async () => {
    await inTransaction(async (client) => {
      await expect(order(client, 'ASSIGNED', null)).rejects.toMatchObject({ code: '23514' });
    });
    await inTransaction(async (client) => {
      await expect(order(client, 'CONTACTED', null)).rejects.toMatchObject({ code: '23514' });
    });
    await inTransaction(async (client) => {
      const courier = await user(client, '0900000922', 'COURIER');
      await expect(order(client, 'ASSIGNED', courier)).resolves.toBeTruthy();
    });
  });

  it('rejects a negative failed contact count', async () => {
    await inTransaction(async (client) => {
      const courier = await user(client, '0900000923', 'COURIER');
      const id = await order(client, 'ASSIGNED', courier);
      await expect(
        client.query('UPDATE orders SET failed_contact_count = -1 WHERE id = $1', [id]),
      ).rejects.toMatchObject({ code: '23514' });
    });
  });

  it('accepts each contact client id only once', async () => {
    await inTransaction(async (client) => {
      const courier = await user(client, '0900000924', 'COURIER');
      const id = await order(client, 'ASSIGNED', courier);
      const insert = () =>
        client.query(
          `INSERT INTO order_events (order_id, type, actor_id, client_id, recorded_at)
           VALUES ($1, 'CONTACT_FAILED', $2, '6f1c1b2e-0d8a-4c7e-9a52-5d1f7c2b9e11', now())`,
          [id, courier],
        );
      await insert();
      await expect(insert()).rejects.toMatchObject({ code: '23505' });
    });
  });

  it('keeps device tokens unique and removes devices with their session', async () => {
    await inTransaction(async (client) => {
      const courier = await user(client, '0900000925', 'COURIER');
      const session = await client.query<{ id: string }>(
        "INSERT INTO sessions (user_id, token_hash, app) VALUES ($1, 'hash-925', 'COURIER_APP') RETURNING id",
        [courier],
      );
      const insert = () =>
        client.query(
          "INSERT INTO devices (token, user_id, session_id, platform) VALUES ('token-925', $1, $2, 'ANDROID')",
          [courier, session.rows[0].id],
        );
      await insert();
      await client.query('SAVEPOINT before_duplicate');
      await expect(insert()).rejects.toMatchObject({ code: '23505' });
      await client.query('ROLLBACK TO SAVEPOINT before_duplicate');
      await client.query('DELETE FROM sessions WHERE id = $1', [session.rows[0].id]);
      const left = await client.query("SELECT 1 FROM devices WHERE token = 'token-925'");
      expect(left.rowCount).toBe(0);
    });
  });

  it('records rejections and keeps the return mark only on NEW orders', async () => {
    const types = await pool.query<{ value: string }>(
      'SELECT unnest(enum_range(NULL::order_event_type))::text AS value',
    );
    expect(types.rows.map((row) => row.value)).toContain('REJECTED');
    await inTransaction(async (client) => {
      const courier = await user(client, '0900000926', 'COURIER');
      const id = await order(client, 'NEW', null);
      await client.query(
        "UPDATE orders SET returned_by_id = $1, returned_at = now(), return_reason = 'Trùng giờ' WHERE id = $2",
        [courier, id],
      );
      await expect(
        client.query("UPDATE orders SET status = 'ASSIGNED', assignee_id = $1 WHERE id = $2", [courier, id]),
      ).rejects.toMatchObject({ code: '23514' });
    });
  });
});
