import { spawnSync } from 'node:child_process';
import { join } from 'node:path';
import request from 'supertest';
import { startServer } from './start-server';

type FilterResult = { status: number; body: Record<string, unknown> };

function filterError(kind: 'internal' | 'health'): FilterResult {
  const script = `
const { ServiceUnavailableException } = require('@nestjs/common');
const { ApiExceptionFilter } = require('./dist/common/api-exception.filter.js');
const exception = process.env.ERROR_KIND === 'health'
  ? new ServiceUnavailableException({ status: 'error', version: '0.1.0', database: 'down' })
  : new Error('private database connection details');
const result = { status: 0, body: null };
const response = {
  status(code) { result.status = code; return this; },
  json(body) { result.body = body; return this; },
};
const host = { switchToHttp: () => ({ getResponse: () => response }) };
new ApiExceptionFilter().catch(exception, host);
console.log(JSON.stringify(result));
`;
  const run = spawnSync('node', ['-e', script], {
    cwd: join(__dirname, '..'),
    env: { ...process.env, ERROR_KIND: kind },
    encoding: 'utf8',
    timeout: 10000,
  });
  if (run.status !== 0) throw new Error(`ApiExceptionFilter exited ${run.status}: ${run.stderr}`);
  return JSON.parse(run.stdout.trim()) as FilterResult;
}

describe('API error format', () => {
  let server: Awaited<ReturnType<typeof startServer>>;

  beforeAll(async () => { server = await startServer(); });
  afterAll(async () => server?.stop());

  it('returns a code and a Vietnamese message for an unknown route', async () => {
    const response = await request(server.url).get('/not-a-route');
    expect(response.status).toBe(404);
    expect(response.body).toEqual({ code: 'NOT_FOUND', message: expect.any(String) });
    expect(response.body.message).toMatch(/[À-ỹ]/);
  });

  it('hides internal exception details', () => {
    const result = filterError('internal');
    expect(result.status).toBe(500);
    expect(result.body).toEqual({ code: 'INTERNAL_ERROR', message: expect.any(String) });
    expect(JSON.stringify(result.body)).not.toContain('private database connection details');
  });

  it('preserves the Phase 0 health error body', () => {
    expect(filterError('health')).toEqual({
      status: 503,
      body: { status: 'error', version: '0.1.0', database: 'down' },
    });
  });
});
