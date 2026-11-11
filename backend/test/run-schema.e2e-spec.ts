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

/** Một nhân viên và [count] đơn Đã liên hệ của người đó, trong giao dịch đang mở. */
async function seed(client: PoolClient, count = 2): Promise<{ courier: string; orders: string[] }> {
  const courier = (
    await client.query<{ id: string }>(
      "INSERT INTO users (full_name, phone, role) VALUES ('Người Chạy', '0900000701', 'COURIER') RETURNING id",
    )
  ).rows[0].id;
  const orders: string[] = [];
  for (let index = 0; index < count; index++) {
    const customer = (
      await client.query<{ id: string }>("INSERT INTO customers (name, phones) VALUES ('khách', ARRAY['0900000711']) RETURNING id")
    ).rows[0].id;
    const order = await client.query<{ id: string }>(
      `INSERT INTO orders (customer_id, customer_name, phones, district, address, ceremony_date, ceremony_time,
         package_name, price_vnd, deposit_vnd, source, status, created_by_id, assignee_id)
       VALUES ($1, 'khách', ARRAY['0900000711'], 'Quận 1', '1 Đường Mẫu', '2026-11-20', '09:00',
         'Gói 1', 999000, 0, 'MANUAL', 'ON_THE_WAY', $2, $2) RETURNING id`,
      [customer, courier],
    );
    orders.push(order.rows[0].id);
  }
  return { courier, orders };
}

const RUN_A = '0b6f4a1e-1111-4c7e-9a52-5d1f7c2b9e01';
const RUN_B = '0b6f4a1e-2222-4c7e-9a52-5d1f7c2b9e02';
const RUN_C = '0b6f4a1e-3333-4c7e-9a52-5d1f7c2b9e03';

afterAll(async () => pool.end());

describe('delivery run database constraints', () => {
  it('knows the new order statuses and defaults the late warning to 30 minutes', async () => {
    await inTransaction(async (client) => {
      const { orders } = await seed(client, 1);
      await client.query("UPDATE orders SET status = 'ARRIVED' WHERE id = $1", [orders[0]]);
    });
    const settings = await pool.query<{ late_minutes: number }>('SELECT late_minutes FROM company_settings WHERE id = 1');
    expect(settings.rows[0].late_minutes).toBe(30);
  });

  it('keeps the late warning between 10 and 120 minutes', async () => {
    for (const value of [9, 121]) {
      await inTransaction(async (client) => {
        await expect(client.query('UPDATE company_settings SET late_minutes = $1', [value])).rejects.toMatchObject({
          code: '23514',
        });
      });
    }
  });

  it('allows one open run per courier', async () => {
    await inTransaction(async (client) => {
      const { courier, orders } = await seed(client);
      await client.query('INSERT INTO runs (id, order_id, courier_id, started_at) VALUES ($1, $2, $3, now())', [
        RUN_A,
        orders[0],
        courier,
      ]);
      await expect(
        client.query('INSERT INTO runs (id, order_id, courier_id, started_at) VALUES ($1, $2, $3, now())', [
          RUN_B,
          orders[1],
          courier,
        ]),
      ).rejects.toMatchObject({ code: '23505' });
    });
  });

  it('allows a new run on an order only after the previous one was cancelled', async () => {
    await inTransaction(async (client) => {
      const { courier, orders } = await seed(client, 1);
      await client.query(
        "INSERT INTO runs (id, order_id, courier_id, started_at, cancelled_at, cancel_reason) VALUES ($1, $2, $3, now(), now(), 'COURIER')",
        [RUN_A, orders[0], courier],
      );
      await client.query(
        "INSERT INTO runs (id, order_id, courier_id, started_at, arrived_at, gps_state) VALUES ($1, $2, $3, now(), now(), 'OK')",
        [RUN_B, orders[0], courier],
      );
      await expect(
        client.query('INSERT INTO runs (id, order_id, courier_id, started_at) VALUES ($1, $2, $3, now())', [
          RUN_C,
          orders[0],
          courier,
        ]),
      ).rejects.toMatchObject({ code: '23505' });
    });
  });

  it('never marks a run both arrived and cancelled, and keeps distances in range', async () => {
    for (const sql of [
      "INSERT INTO runs (id, order_id, courier_id, started_at, arrived_at, cancelled_at, cancel_reason) VALUES ($1, $2, $3, now(), now(), now(), 'COURIER')",
      'INSERT INTO runs (id, order_id, courier_id, started_at, gps_meters) VALUES ($1, $2, $3, now(), -1)',
      'INSERT INTO runs (id, order_id, courier_id, started_at, edited_meters) VALUES ($1, $2, $3, now(), 500001)',
    ]) {
      await inTransaction(async (client) => {
        const { courier, orders } = await seed(client, 1);
        await expect(client.query(sql, [RUN_A, orders[0], courier])).rejects.toMatchObject({ code: '23514' });
      });
    }
  });

  it('stores each point once per sequence number and drops points with their run', async () => {
    await inTransaction(async (client) => {
      const { courier, orders } = await seed(client, 1);
      await client.query('INSERT INTO runs (id, order_id, courier_id, started_at) VALUES ($1, $2, $3, now())', [
        RUN_A,
        orders[0],
        courier,
      ]);
      const point = () =>
        client.query(
          'INSERT INTO run_points (run_id, seq, lat, lng, accuracy, recorded_at) VALUES ($1, 1, 10.77, 106.7, 5, now())',
          [RUN_A],
        );
      await point();
      await expect(point()).rejects.toMatchObject({ code: '23505' });
    });
    await inTransaction(async (client) => {
      const { courier, orders } = await seed(client, 1);
      await client.query('INSERT INTO runs (id, order_id, courier_id, started_at) VALUES ($1, $2, $3, now())', [
        RUN_A,
        orders[0],
        courier,
      ]);
      await client.query(
        'INSERT INTO run_points (run_id, seq, lat, lng, accuracy, recorded_at) VALUES ($1, 1, 10.77, 106.7, 5, now())',
        [RUN_A],
      );
      await client.query('DELETE FROM runs WHERE id = $1', [RUN_A]);
      expect((await client.query('SELECT 1 FROM run_points WHERE run_id = $1', [RUN_A])).rowCount).toBe(0);
    });
  });
});
