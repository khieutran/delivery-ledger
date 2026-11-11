import { existsSync, mkdtempSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { startServer } from './start-server';
import { clearAuthTestData, clearOrderTestData, createAuthUser } from './support/api';
import { testPool } from './support/db';
import { insertOrders } from './support/orders';

const pool = testPool();
const OLD_RUN = '5c0ffee0-0000-4000-8000-000000000001';
const NEW_RUN = '5c0ffee0-0000-4000-8000-000000000002';

describe('removing expired location points and photos', () => {
  const uploadDir = mkdtempSync(join(tmpdir(), 'sgh-retention-'));

  afterAll(async () => {
    try {
      await clearOrderTestData();
    } finally {
      await pool.end();
    }
  });

  it('drops points older than 30 days and photos older than 12 months, keeping distances and times', async () => {
    await clearOrderTestData();
    await clearAuthTestData();
    const adminId = await createAuthUser({ phone: '0900000761', role: 'ADMIN' });
    const courierId = await createAuthUser({ phone: '0900000762', role: 'COURIER' });
    const [oldOrder, newOrder] = await insertOrders(adminId, [{}, {}]);
    await pool.query(
      "UPDATE orders SET status = 'ARRIVED', assignee_id = $2, assigned_at = now() WHERE id = ANY($1)",
      [[oldOrder, newOrder], courierId],
    );
    for (const [run, order, age] of [
      [OLD_RUN, oldOrder, '400 days'],
      [NEW_RUN, newOrder, '5 days'],
    ] as const) {
      await pool.query(
        `INSERT INTO runs (id, order_id, courier_id, started_at, arrived_at, gps_meters)
         VALUES ($1, $2, $3, now() - $4::interval, now() - $4::interval, 2400)`,
        [run, order, courierId, age],
      );
      await pool.query(
        `INSERT INTO run_points (run_id, seq, lat, lng, accuracy, recorded_at)
         VALUES ($1, 0, 10.77, 106.7, 5, now() - $2::interval)`,
        [run, age],
      );
      writeFileSync(join(uploadDir, `${run}.jpg`), Buffer.from([0xff, 0xd8, 0xff, 0xd9]));
      await pool.query(
        `INSERT INTO run_photos (run_id, file_name, taken_at, size_bytes, created_at)
         VALUES ($1, $2, now() - $3::interval, 4, now() - $3::interval)`,
        [run, `${run}.jpg`, age],
      );
    }
    // Điểm 40 ngày tuổi của lượt mới: quá 30 ngày nên cũng bị xóa.
    await pool.query(
      `INSERT INTO run_points (run_id, seq, lat, lng, accuracy, recorded_at)
       VALUES ($1, 1, 10.77, 106.7, 5, now() - interval '40 days')`,
      [NEW_RUN],
    );

    // Máy chủ dọn dữ liệu ngay khi khởi động.
    const server = await startServer({ UPLOAD_DIR: uploadDir });
    try {
      let points: number[] = [];
      for (let attempt = 0; attempt < 50; attempt++) {
        points = (await pool.query<{ seq: number }>('SELECT seq FROM run_points ORDER BY run_id, seq')).rows.map(
          (row) => row.seq,
        );
        if (points.length === 1) break;
        await new Promise((resolve) => setTimeout(resolve, 100));
      }
      expect(points).toEqual([0]);
      const photos = (await pool.query<{ run_id: string }>('SELECT run_id FROM run_photos')).rows.map((row) => row.run_id);
      expect(photos).toEqual([NEW_RUN]);
      expect(existsSync(join(uploadDir, `${OLD_RUN}.jpg`))).toBe(false);
      expect(existsSync(join(uploadDir, `${NEW_RUN}.jpg`))).toBe(true);
      const runs = (await pool.query<{ gps_meters: number }>('SELECT gps_meters FROM runs ORDER BY id')).rows;
      expect(runs.map((row) => row.gps_meters)).toEqual([2400, 2400]);
    } finally {
      await server.stop();
    }
  });

  it('drops report photos older than 12 months and orphan photos older than 7 days (Phase 6)', async () => {
    await clearOrderTestData();
    await clearAuthTestData();
    const adminId = await createAuthUser({ phone: '0900000763', role: 'ADMIN' });
    const courierId = await createAuthUser({ phone: '0900000764', role: 'COURIER' });
    const [order] = await insertOrders(adminId, [{}]);
    await pool.query("UPDATE orders SET status = 'COMPLETED', assignee_id = $2 WHERE id = $1", [order, courierId]);
    const COMPLETION = '5c0ffee0-0000-4000-8000-0000000000c1';
    await pool.query(
      `INSERT INTO order_completions (id, order_id, courier_id, completed_at, due_vnd, method, cash_vnd, transfer_vnd)
       VALUES ($1, $2, $3, now(), 0, 'NONE', 0, 0)`,
      [COMPLETION, order, courierId],
    );
    const photos = [
      ['5c0ffee0-0000-4000-8000-0000000000a1', COMPLETION, '400 days'], // hết hạn 12 tháng
      ['5c0ffee0-0000-4000-8000-0000000000a2', COMPLETION, '10 days'], // giữ
      ['5c0ffee0-0000-4000-8000-0000000000a3', null, '8 days'], // mồ côi quá 7 ngày
      ['5c0ffee0-0000-4000-8000-0000000000a4', null, '2 days'], // mồ côi còn hạn
    ] as const;
    for (const [id, completion, age] of photos) {
      writeFileSync(join(uploadDir, `${id}.jpg`), Buffer.from([0xff, 0xd8, 0xff, 0xd9]));
      await pool.query(
        `INSERT INTO completion_photos (id, order_id, courier_id, kind, file_name, taken_at, size_bytes, completion_id, created_at)
         VALUES ($1, $2, $3, 'EXTRA', $4, now(), 4, $5, now() - $6::interval)`,
        [id, order, courierId, `${id}.jpg`, completion, age],
      );
    }
    const server = await startServer({ UPLOAD_DIR: uploadDir });
    try {
      let left: string[] = [];
      for (let attempt = 0; attempt < 50; attempt++) {
        left = (await pool.query<{ id: string }>('SELECT id FROM completion_photos ORDER BY id')).rows.map((row) => row.id);
        if (left.length === 2) break;
        await new Promise((resolve) => setTimeout(resolve, 100));
      }
      expect(left).toEqual([photos[1][0], photos[3][0]]);
      expect(existsSync(join(uploadDir, `${photos[0][0]}.jpg`))).toBe(false);
      expect(existsSync(join(uploadDir, `${photos[2][0]}.jpg`))).toBe(false);
      expect(existsSync(join(uploadDir, `${photos[1][0]}.jpg`))).toBe(true);
    } finally {
      await server.stop();
    }
  });
});
