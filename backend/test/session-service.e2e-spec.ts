import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { join } from 'node:path';
import { Pool } from 'pg';
import { clearAuthTestData, type ClientApp } from './support/api';

const testDatabaseUrl = process.env.TEST_DATABASE_URL;
if (!testDatabaseUrl) throw new Error('TEST_DATABASE_URL is required for session tests');
const pool = new Pool({ connectionString: testDatabaseUrl });

const runner = `
const { PrismaPg } = require('@prisma/adapter-pg');
const { PrismaClient } = require('./dist/generated/prisma/client.js');
const { SessionService } = require('./dist/auth/session.service.js');
(async () => {
  const prisma = new PrismaClient({ adapter: new PrismaPg({ connectionString: process.env.TEST_DATABASE_URL }) });
  try {
    const service = new SessionService(prisma);
    const result = await service[process.env.SESSION_METHOD](...JSON.parse(process.env.SESSION_ARGS));
    console.log(JSON.stringify(result ?? null));
  } finally {
    await prisma.$disconnect();
  }
})().catch(error => { console.error(error); process.exitCode = 1; });
`;

function serviceCall<T>(method: string, ...args: unknown[]): T {
  const run = spawnSync('node', ['-e', runner], {
    cwd: join(__dirname, '..'),
    env: {
      ...process.env,
      TEST_DATABASE_URL: testDatabaseUrl,
      SESSION_METHOD: method,
      SESSION_ARGS: JSON.stringify(args),
    },
    encoding: 'utf8',
    timeout: 10000,
  });
  if (run.status !== 0) {
    throw new Error(`SessionService subprocess exited ${run.status}: ${run.stderr}`);
  }
  return JSON.parse(run.stdout.trim()) as T;
}

async function createUser(phone: string, role: 'ADMIN' | 'COURIER'): Promise<string> {
  const result = await pool.query<{ id: string }>(
    'INSERT INTO users (full_name, phone, role) VALUES ($1, $2, $3) RETURNING id',
    ['Người Mẫu', phone, role],
  );
  return result.rows[0].id;
}

beforeEach(async () => clearAuthTestData());
afterAll(async () => pool.end());

describe('SessionService with PostgreSQL', () => {
  it('returns an opaque token, stores only its SHA-256, and resolves it', async () => {
    const userId = await createUser('0900000061', 'ADMIN');
    const token = serviceCall<string>('createSession', userId, 'ADMIN_WEB');
    expect(token).toMatch(/^[A-Za-z0-9_-]{43}$/);
    const stored = await pool.query<{ token_hash: string }>('SELECT token_hash FROM sessions');
    expect(stored.rows).toEqual([{ token_hash: createHash('sha256').update(token).digest('hex') }]);
    expect(stored.rows[0].token_hash).not.toBe(token);
    const session = serviceCall<{ userId: string; app: ClientApp }>('findActiveSession', token);
    expect(session).toMatchObject({ userId, app: 'ADMIN_WEB' });
  });

  it.each([
    ['ADMIN_WEB', 'ADMIN', '0900000062', '12 hours 1 minute', '11 hours 59 minutes'],
    ['COURIER_APP', 'COURIER', '0900000063', '30 days 1 minute', '29 days 23 hours'],
  ] as const)('expires %s after inactivity', async (app, role, phone, expired, valid) => {
    const userId = await createUser(phone, role);
    const token = serviceCall<string>('createSession', userId, app);
    const hash = createHash('sha256').update(token).digest('hex');
    await pool.query(`UPDATE sessions SET last_used_at = now() - interval '${expired}' WHERE token_hash = $1`, [hash]);
    expect(serviceCall<unknown>('findActiveSession', token)).toBeNull();
    await pool.query(`UPDATE sessions SET last_used_at = now() - interval '${valid}' WHERE token_hash = $1`, [hash]);
    expect(serviceCall<{ userId: string }>('findActiveSession', token)).toMatchObject({ userId });
    const refreshed = await pool.query<{ last_used_at: Date }>(
      'SELECT last_used_at FROM sessions WHERE token_hash = $1', [hash],
    );
    expect(Date.now() - refreshed.rows[0].last_used_at.getTime()).toBeLessThan(60_000);
  });

  it('revokes one token without revoking another', async () => {
    const userId = await createUser('0900000064', 'COURIER');
    const first = serviceCall<string>('createSession', userId, 'COURIER_APP');
    const second = serviceCall<string>('createSession', userId, 'COURIER_APP');
    serviceCall('revokeSession', first);
    expect(serviceCall<unknown>('findActiveSession', first)).toBeNull();
    expect(serviceCall<{ userId: string }>('findActiveSession', second)).toMatchObject({ userId });
  });

  it('revokes every user session except the current token', async () => {
    const userId = await createUser('0900000065', 'ADMIN');
    const current = serviceCall<string>('createSession', userId, 'ADMIN_WEB');
    const other = serviceCall<string>('createSession', userId, 'ADMIN_WEB');
    serviceCall('revokeUserSessions', userId, current);
    expect(serviceCall<{ userId: string }>('findActiveSession', current)).toMatchObject({ userId });
    expect(serviceCall<unknown>('findActiveSession', other)).toBeNull();
  });
});
