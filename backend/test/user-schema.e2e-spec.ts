import type { PoolClient } from 'pg';
import { testPool } from './support/db';

const testDatabaseUrl = process.env.TEST_DATABASE_URL;
if (!testDatabaseUrl) {
  throw new Error('TEST_DATABASE_URL is required for PostgreSQL integration tests');
}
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

describe('users database constraints', () => {
  it('rejects a duplicate phone', async () => {
    await inTransaction(async (client) => {
      await client.query(
        'INSERT INTO users (full_name, phone, role) VALUES ($1, $2, $3)',
        ['Người Mẫu Một', '0900000011', 'ADMIN'],
      );
      await expect(
        client.query('INSERT INTO users (full_name, phone, role) VALUES ($1, $2, $3)', [
          'Người Mẫu Hai',
          '0900000011',
          'COURIER',
        ]),
      ).rejects.toMatchObject({ code: '23505' });
    });
  });

  it('rejects a phone that is not exactly ten digits', async () => {
    await inTransaction(async (client) => {
      await expect(
        client.query('INSERT INTO users (full_name, phone, role) VALUES ($1, $2, $3)', [
          'Người Mẫu',
          '090000001',
          'COURIER',
        ]),
      ).rejects.toMatchObject({ code: '23514' });
    });
  });

  it('rejects an empty full name', async () => {
    await inTransaction(async (client) => {
      await expect(
        client.query('INSERT INTO users (full_name, phone, role) VALUES ($1, $2, $3)', [
          '',
          '0900000012',
          'ADMIN',
        ]),
      ).rejects.toMatchObject({ code: '23514' });
    });
  });
});
