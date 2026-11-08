import { Pool } from 'pg';
import { startServer } from './start-server';
import { clearAuthTestData, createAuthUser } from './support/api';

const pool = new Pool({ connectionString: process.env.TEST_DATABASE_URL });

async function addDevice(userId: string, token: string): Promise<void> {
  const session = await pool.query<{ id: string }>(
    "INSERT INTO sessions (user_id, token_hash, app) VALUES ($1, $2, 'COURIER_APP') RETURNING id",
    [userId, `hash-${token}`],
  );
  await pool.query("INSERT INTO devices (token, user_id, session_id, platform) VALUES ($1, $2, $3, 'ANDROID')", [
    token,
    userId,
    session.rows[0].id,
  ]);
}

async function statuses(): Promise<[string, string, string | null][]> {
  const result = await pool.query<{ title: string; status: string; error: string | null }>(
    'SELECT title, status, error FROM notifications ORDER BY title',
  );
  return result.rows.map((row) => [row.title, row.status, row.error]);
}

afterAll(async () => pool.end());

describe('notifications left pending by a stopped server', () => {
  it('are sent once on start, recent ones are left for their own request', async () => {
    await clearAuthTestData();
    const withDevice = await createAuthUser({ phone: '0900000941', role: 'COURIER' });
    const withoutDevice = await createAuthUser({ phone: '0900000942', role: 'COURIER' });
    await addDevice(withDevice, 'token-941');
    await pool.query(
      `INSERT INTO notifications (recipient_id, kind, title, body, data, created_at) VALUES
         ($1, 'ORDER_CANCELLED', 'a-cũ-có-máy', 'x', '{}', now() - interval '5 minutes'),
         ($2, 'ORDER_CANCELLED', 'b-cũ-không-máy', 'x', '{}', now() - interval '5 minutes'),
         ($1, 'ORDER_CANCELLED', 'c-mới', 'x', '{}', now())`,
      [withDevice, withoutDevice],
    );

    const server = await startServer();
    try {
      let rows = await statuses();
      for (let attempt = 0; attempt < 50 && rows.filter((row) => row[1] === 'PENDING').length > 1; attempt++) {
        await new Promise((resolve) => setTimeout(resolve, 50));
        rows = await statuses();
      }
      expect(rows).toEqual([
        ['a-cũ-có-máy', 'FAKE', null],
        ['b-cũ-không-máy', 'FAILED', 'NO_DEVICE'],
        ['c-mới', 'PENDING', null],
      ]);
    } finally {
      await server.stop();
    }
  });
});
