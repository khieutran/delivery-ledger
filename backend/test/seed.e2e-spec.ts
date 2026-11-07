import { spawnSync } from 'node:child_process';
import { join } from 'node:path';
import { Pool } from 'pg';
import { startServer } from './start-server';
import { login } from './support/api';

const testDatabaseUrl = process.env.TEST_DATABASE_URL;
if (!testDatabaseUrl) throw new Error('TEST_DATABASE_URL is required for seed integration tests');
const pool = new Pool({ connectionString: testDatabaseUrl });
const seedPath = join(__dirname, '../dist/seed/seed.js');

function runSeed(appEnv = 'development') {
  return spawnSync('node', [seedPath], {
    cwd: join(__dirname, '..'),
    env: { ...process.env, DATABASE_URL: testDatabaseUrl, APP_ENV: appEnv },
    encoding: 'utf8',
  });
}

async function users() {
  const result = await pool.query<{ phone: string; role: string }>(
    'SELECT phone, role FROM users ORDER BY phone',
  );
  return result.rows;
}

beforeEach(async () => { await pool.query('TRUNCATE users CASCADE'); });
afterAll(async () => { await pool.end(); });

describe('seed with real PostgreSQL', () => {
  it('lets both sample accounts sign in and keeps a changed password on a second run', async () => {
    expect(runSeed().status).toBe(0);
    const server = await startServer();
    try {
      expect((await login(server.url, '0900000001', 'SoGiaoHang@2026', 'ADMIN_WEB')).status).toBe(200);
      expect((await login(server.url, '0900000002', 'SoGiaoHang@2026', 'COURIER_APP')).status).toBe(200);

      await pool.query("UPDATE users SET password_hash = 'changed' WHERE phone = '0900000002'");
      expect(runSeed().status).toBe(0);
      const kept = await pool.query<{ password_hash: string }>(
        "SELECT password_hash FROM users WHERE phone = '0900000002'",
      );
      expect(kept.rows[0].password_hash).toBe('changed');
    } finally {
      await server.stop();
    }
  });

  it('creates exactly one ADMIN and one COURIER and stays idempotent after three runs', async () => {
    for (let index = 0; index < 3; index++) {
      const run = runSeed();
      expect(run.status).toBe(0);
      expect(await users()).toEqual([
        { phone: '0900000001', role: 'ADMIN' },
        { phone: '0900000002', role: 'COURIER' },
      ]);
    }
  });

  it('rejects production and leaves existing data unchanged', async () => {
    await pool.query(
      'INSERT INTO users (full_name, phone, role) VALUES ($1, $2, $3)',
      ['Người Kiểm Tra', '0900000099', 'ADMIN'],
    );
    const before = await users();
    const run = runSeed('production');
    expect(run.status).not.toBe(0);
    expect(run.stderr + run.stdout).toMatch(/production/i);
    expect(await users()).toEqual(before);
  });
});
