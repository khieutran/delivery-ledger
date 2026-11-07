import { spawnSync } from 'node:child_process';
import { join } from 'node:path';
import { Pool } from 'pg';
import { clearAuthTestData } from './support/api';

const testDatabaseUrl = process.env.TEST_DATABASE_URL;
if (!testDatabaseUrl) throw new Error('TEST_DATABASE_URL is required for security log tests');
const pool = new Pool({ connectionString: testDatabaseUrl });

function record(type: string, actorId: string | null, targetId: string | null): void {
  const script = `
const { PrismaPg } = require('@prisma/adapter-pg');
const { PrismaClient } = require('./dist/generated/prisma/client.js');
const { SecurityLogService } = require('./dist/security-log/security-log.service.js');
(async () => {
  const prisma = new PrismaClient({ adapter: new PrismaPg({ connectionString: process.env.TEST_DATABASE_URL }) });
  try {
    await new SecurityLogService(prisma).record(process.env.EVENT_TYPE, process.env.ACTOR_ID || null, process.env.TARGET_ID || null);
  } finally {
    await prisma.$disconnect();
  }
})().catch(error => { console.error(error); process.exitCode = 1; });
`;
  const run = spawnSync('node', ['-e', script], {
    cwd: join(__dirname, '..'),
    env: {
      ...process.env,
      TEST_DATABASE_URL: testDatabaseUrl,
      EVENT_TYPE: type,
      ACTOR_ID: actorId ?? '',
      TARGET_ID: targetId ?? '',
    },
    encoding: 'utf8',
    timeout: 10000,
  });
  if (run.status !== 0) throw new Error(`SecurityLogService exited ${run.status}: ${run.stderr}`);
}

async function createUser(phone: string): Promise<string> {
  const result = await pool.query<{ id: string }>(
    'INSERT INTO users (full_name, phone, role) VALUES ($1, $2, $3) RETURNING id',
    ['Người Mẫu', phone, 'ADMIN'],
  );
  return result.rows[0].id;
}

beforeEach(async () => clearAuthTestData());
afterAll(async () => pool.end());

describe('SecurityLogService with PostgreSQL', () => {
  it('records event type, actor, target, and time without secret fields', async () => {
    const actorId = await createUser('0900000051');
    const targetId = await createUser('0900000052');
    record('ACCOUNT_LOCKED', actorId, targetId);
    const result = await pool.query<Record<string, unknown>>('SELECT * FROM security_events');
    expect(result.rows).toHaveLength(1);
    expect(Object.keys(result.rows[0]).sort()).toEqual(
      ['actor_user_id', 'created_at', 'id', 'target_user_id', 'type'],
    );
    expect(result.rows[0]).toMatchObject({
      type: 'ACCOUNT_LOCKED',
      actor_user_id: actorId,
      target_user_id: targetId,
      created_at: expect.any(Date),
    });
  });

  it('does not record an unknown login phone or a password for a failed login', async () => {
    record('LOGIN_FAILURE', null, null);
    const result = await pool.query<Record<string, unknown>>('SELECT * FROM security_events');
    expect(result.rows).toHaveLength(1);
    expect(result.rows[0]).toMatchObject({
      type: 'LOGIN_FAILURE',
      actor_user_id: null,
      target_user_id: null,
    });
    expect(JSON.stringify(result.rows[0])).not.toContain('0900000099');
  });
});
