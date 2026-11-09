import type { PoolClient } from 'pg';
import { testPool } from './support/db';

const pool = testPool();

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

afterAll(async () => pool.end());

describe('daily route database constraints', () => {
  it('has exactly one company settings row with defaults', async () => {
    const result = await pool.query<{ id: number; near_minutes: number; address: string }>(
      'SELECT id, near_minutes, address FROM company_settings',
    );
    expect(result.rows).toEqual([expect.objectContaining({ id: 1, near_minutes: expect.any(Number) })]);
    await inTransaction(async (client) => {
      await expect(client.query("INSERT INTO company_settings (id, name, address) VALUES (2, 'x', 'y')")).rejects.toMatchObject(
        { code: '23514' },
      );
    });
  });

  it('keeps the warning threshold between 15 and 240 minutes', async () => {
    for (const value of [14, 241]) {
      await inTransaction(async (client) => {
        await expect(client.query('UPDATE company_settings SET near_minutes = $1', [value])).rejects.toMatchObject({
          code: '23514',
        });
      });
    }
  });

  it('allows one route per courier per day', async () => {
    await inTransaction(async (client) => {
      const courier = await client.query<{ id: string }>(
        "INSERT INTO users (full_name, phone, role) VALUES ('Người Tuyến', '0900000931', 'COURIER') RETURNING id",
      );
      const insert = () =>
        client.query("INSERT INTO routes (courier_id, day, order_ids, confirmed_at) VALUES ($1, '2026-11-12', '{}', now())", [
          courier.rows[0].id,
        ]);
      await insert();
      await expect(insert()).rejects.toMatchObject({ code: '23505' });
    });
  });
});
