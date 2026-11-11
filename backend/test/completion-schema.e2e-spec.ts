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

/** Một nhân viên và một đơn Đã tới của người đó, trong giao dịch đang mở. */
async function seed(client: PoolClient): Promise<{ courier: string; order: string }> {
  const courier = (
    await client.query<{ id: string }>(
      "INSERT INTO users (full_name, phone, role) VALUES ('Người Giao', '0900000801', 'COURIER') RETURNING id",
    )
  ).rows[0].id;
  const customer = (
    await client.query<{ id: string }>("INSERT INTO customers (name, phones) VALUES ('khách', ARRAY['0900000811']) RETURNING id")
  ).rows[0].id;
  const order = (
    await client.query<{ id: string }>(
      `INSERT INTO orders (customer_id, customer_name, phones, district, address, ceremony_date, ceremony_time,
         package_name, price_vnd, deposit_vnd, source, status, created_by_id, assignee_id)
       VALUES ($1, 'khách', ARRAY['0900000811'], 'Quận 1', '1 Đường Mẫu', '2026-11-20', '09:00',
         'Gói 1', 1500000, 500000, 'MANUAL', 'ARRIVED', $2, $2) RETURNING id`,
      [customer, courier],
    )
  ).rows[0].id;
  return { courier, order };
}

const COMPLETION = '5c0f1a2b-1111-4c7e-9a52-5d1f7c2b9e01';
const COMPLETION_2 = '5c0f1a2b-2222-4c7e-9a52-5d1f7c2b9e02';
const PHOTO = '5c0f1a2b-3333-4c7e-9a52-5d1f7c2b9e03';
const SHIFT = '5c0f1a2b-4444-4c7e-9a52-5d1f7c2b9e04';
const RECON = '5c0f1a2b-5555-4c7e-9a52-5d1f7c2b9e05';

afterAll(async () => pool.end());

describe('order completion database (Phase 6)', () => {
  it('has the completed status and the bank account columns, empty by default', async () => {
    await inTransaction(async (client) => {
      const { order } = await seed(client);
      await client.query("UPDATE orders SET status = 'COMPLETED' WHERE id = $1", [order]);
    });
    const settings = await pool.query<{ bank_bin: string; bank_account: string; bank_account_name: string }>(
      'SELECT bank_bin, bank_account, bank_account_name FROM company_settings WHERE id = 1',
    );
    expect(settings.rows[0]).toEqual({ bank_bin: '', bank_account: '', bank_account_name: '' });
  });

  it('requires an assignee on a completed order', async () => {
    await inTransaction(async (client) => {
      const { order } = await seed(client);
      await expect(
        client.query("UPDATE orders SET status = 'COMPLETED', assignee_id = NULL WHERE id = $1", [order]),
      ).rejects.toMatchObject({ code: '23514' });
    });
  });

  it('ships one default wage rate: 120.000đ, 100.000đ, 15 km free, 5.000đ/km from 2026-01-01', async () => {
    const rates = await pool.query(
      `SELECT first_order_vnd, next_order_vnd, free_meters, per_km_vnd, to_char(effective_from, 'YYYY-MM-DD') AS effective_from
       FROM wage_rates WHERE created_by_id IS NULL`,
    );
    expect(rates.rows).toEqual([
      { first_order_vnd: 120000, next_order_vnd: 100000, free_meters: 15000, per_km_vnd: 5000, effective_from: '2026-01-01' },
    ]);
  });

  it('rejects negative money in wage rates', async () => {
    for (const column of ['first_order_vnd', 'next_order_vnd', 'free_meters', 'per_km_vnd']) {
      await inTransaction(async (client) => {
        await expect(
          client.query(`UPDATE wage_rates SET ${column} = -1 WHERE created_by_id IS NULL`),
        ).rejects.toMatchObject({ code: '23514' });
      });
    }
  });

  it('keeps one completion per order, with photos, wage, shift and reconciliation links', async () => {
    await inTransaction(async (client) => {
      const { courier, order } = await seed(client);
      await client.query(
        `INSERT INTO completion_photos (id, order_id, courier_id, kind, file_name, taken_at, size_bytes)
         VALUES ($1, $2, $3, 'BEFORE', 'a.jpg', now(), 10)`,
        [PHOTO, order, courier],
      );
      await client.query(
        `INSERT INTO order_completions (id, order_id, courier_id, completed_at, due_vnd, method, cash_vnd, transfer_vnd)
         VALUES ($1, $2, $3, now(), 1000000, 'CASH', 1000000, 0)`,
        [COMPLETION, order, courier],
      );
      await client.query('UPDATE completion_photos SET completion_id = $1 WHERE id = $2', [COMPLETION, PHOTO]);
      const rate = (await client.query<{ id: string }>('SELECT id FROM wage_rates LIMIT 1')).rows[0].id;
      await client.query(
        `INSERT INTO shifts (id, courier_id, closed_at, order_count, cash_vnd, wage_vnd, due_vnd)
         VALUES ($1, $2, now(), 1, 1000000, 120000, 880000)`,
        [SHIFT, courier],
      );
      await client.query(
        `INSERT INTO order_wages (order_id, courier_id, day, first_of_day, meters, missing_km, order_fee_vnd, km_fee_vnd,
           total_vnd, rate_id, shift_id)
         VALUES ($1, $2, '2026-11-20', true, 12000, false, 120000, 0, 120000, $3, $4)`,
        [order, courier, rate, SHIFT],
      );
      const recon = await client.query<{ number: number }>(
        `INSERT INTO reconciliations (id, created_by_id, order_count, cash_vnd, transfer_vnd, transfer_count, wage_vnd,
           due_vnd, received_vnd)
         VALUES ($1, $2, 1, 1000000, 0, 0, 120000, 880000, 880000) RETURNING number`,
        [RECON, courier],
      );
      expect(recon.rows[0].number).toBeGreaterThan(0);
      await client.query('UPDATE order_completions SET reconciliation_id = $1 WHERE id = $2', [RECON, COMPLETION]);
      await expect(
        client.query(
          `INSERT INTO order_completions (id, order_id, courier_id, completed_at, due_vnd, method, cash_vnd, transfer_vnd)
           VALUES ($1, $2, $3, now(), 0, 'NONE', 0, 0)`,
          [COMPLETION_2, order, courier],
        ),
      ).rejects.toMatchObject({ code: '23505' });
    });
  });

  it('rejects negative cash, transfer or due amounts on a completion', async () => {
    for (const column of ['cash_vnd', 'due_vnd', 'transfer_vnd']) {
      await inTransaction(async (client) => {
        const { courier, order } = await seed(client);
        await client.query(
          `INSERT INTO order_completions (id, order_id, courier_id, completed_at, due_vnd, method, cash_vnd, transfer_vnd)
           VALUES ($1, $2, $3, now(), 0, 'NONE', 0, 0)`,
          [COMPLETION, order, courier],
        );
        await expect(
          client.query(`UPDATE order_completions SET ${column} = -1 WHERE id = $1`, [COMPLETION]),
        ).rejects.toMatchObject({ code: '23514' });
      });
    }
  });
});
