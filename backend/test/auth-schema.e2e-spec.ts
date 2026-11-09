import type { PoolClient } from 'pg';
import { testPool } from './support/db';

const testDatabaseUrl = process.env.TEST_DATABASE_URL;
if (!testDatabaseUrl) throw new Error('TEST_DATABASE_URL is required for auth schema tests');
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

afterAll(async () => pool.end());

describe('auth database constraints', () => {
  it('rejects duplicate session token hashes', async () => {
    await inTransaction(async (client) => {
      const user = await client.query<{ id: string }>(
        'INSERT INTO users (full_name, phone, role) VALUES ($1, $2, $3) RETURNING id',
        ['Người Mẫu', '0900000071', 'ADMIN'],
      );
      await client.query(
        'INSERT INTO sessions (user_id, token_hash, app) VALUES ($1, $2, $3)',
        [user.rows[0].id, 'test-token-hash', 'ADMIN_WEB'],
      );
      await expect(client.query(
        'INSERT INTO sessions (user_id, token_hash, app) VALUES ($1, $2, $3)',
        [user.rows[0].id, 'test-token-hash', 'ADMIN_WEB'],
      )).rejects.toMatchObject({ code: '23505' });
    });
  });

  it('rejects a negative failed login count', async () => {
    await inTransaction(async (client) => {
      await expect(client.query(
        'INSERT INTO users (full_name, phone, role, failed_login_count) VALUES ($1, $2, $3, $4)',
        ['Người Mẫu', '0900000072', 'COURIER', -1],
      )).rejects.toMatchObject({ code: '23514' });
    });
  });

  it('rejects a session for an unknown user', async () => {
    await inTransaction(async (client) => {
      await expect(client.query(
        'INSERT INTO sessions (user_id, token_hash, app) VALUES ($1, $2, $3)',
        ['00000000-0000-0000-0000-000000000099', 'another-test-hash', 'COURIER_APP'],
      )).rejects.toMatchObject({ code: '23503' });
    });
  });
});
