import { Pool } from 'pg';

export interface SeedOrder {
  name?: string;
  phone?: string;
  district?: string;
  date?: string;
  time?: string | null;
  price?: number;
  status?: 'NEW' | 'CANCELLED';
}

/** Thêm đơn thẳng vào database cho test đọc. Trả về id theo thứ tự. */
export async function insertOrders(createdById: string, orders: SeedOrder[]): Promise<string[]> {
  const pool = new Pool({ connectionString: process.env.TEST_DATABASE_URL });
  try {
    const ids: string[] = [];
    for (const order of orders) {
      const phone = order.phone ?? '0900000911';
      const customer = await pool.query<{ id: string }>(
        'INSERT INTO customers (name, phones) VALUES ($1, ARRAY[$2]) RETURNING id',
        [order.name ?? 'chị Mẫu', phone],
      );
      const result = await pool.query<{ id: string }>(
        `INSERT INTO orders (customer_id, customer_name, phones, district, address, ceremony_date, ceremony_time,
           package_name, price_vnd, deposit_vnd, source, status, created_by_id)
         VALUES ($1, $2, ARRAY[$3], $4, '12 Đường Mẫu', $5, $6, 'Gói 2', $7, 0, 'EXCEL', $8, $9) RETURNING id`,
        [
          customer.rows[0].id,
          order.name ?? 'chị Mẫu',
          phone,
          order.district ?? 'Quận 1',
          order.date ?? '2026-11-08',
          order.time === undefined ? '09:00' : order.time,
          order.price ?? 1990000,
          order.status ?? 'NEW',
          createdById,
        ],
      );
      ids.push(result.rows[0].id);
    }
    return ids;
  } finally {
    await pool.end();
  }
}

export async function insertManyOrders(createdById: string, count: number): Promise<void> {
  const pool = new Pool({ connectionString: process.env.TEST_DATABASE_URL });
  try {
    const customer = await pool.query<{ id: string }>(
      "INSERT INTO customers (name, phones) VALUES ('chị Nhiều', ARRAY['0900000999']) RETURNING id",
    );
    await pool.query(
      `INSERT INTO orders (customer_id, customer_name, phones, district, address, ceremony_date, ceremony_time,
         package_name, price_vnd, deposit_vnd, source, status, created_by_id)
       SELECT $1, 'chị Nhiều ' || n, ARRAY['0900000999'],
         (ARRAY['Quận 1','Quận 7','Thủ Đức','Bình Thạnh','Gò Vấp'])[1 + n % 5],
         n || ' Đường Mẫu', DATE '2026-11-01' + (n % 20), '09:00', 'Gói 1', 999000, 0, 'EXCEL', 'NEW', $2
       FROM generate_series(1, $3) AS n`,
      [customer.rows[0].id, createdById, count],
    );
  } finally {
    await pool.end();
  }
}
