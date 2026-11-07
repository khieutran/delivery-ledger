import { spawnSync } from 'node:child_process';
import { join } from 'node:path';
import request from 'supertest';
import { startServer } from '../../test/start-server';

type GuardResult = { allowed: boolean; status?: number; code?: string; userId?: string };

function guardCase(
  permission: 'none' | 'public' | 'authenticated' | 'admin' | 'temporary-allowed',
  token?: string,
): GuardResult {
  const script = `
require('reflect-metadata');
const { Reflector } = require('@nestjs/core');
const { AuthGuard } = require('./dist/auth/auth.guard.js');
const { Public, Authenticated, Roles, AllowTemporaryPassword } = require('./dist/auth/decorators.js');
const handler = () => undefined;
if (process.env.PERMISSION === 'public') Public()(handler);
if (process.env.PERMISSION === 'authenticated') Authenticated()(handler);
if (process.env.PERMISSION === 'admin') Roles('ADMIN')(handler);
if (process.env.PERMISSION === 'temporary-allowed') { Authenticated()(handler); AllowTemporaryPassword()(handler); }
const users = {
  'admin-token': { id: 'admin-id', role: 'ADMIN', isActive: true, mustChangePassword: false },
  'courier-token': { id: 'courier-id', role: 'COURIER', isActive: true, mustChangePassword: false },
  'temporary-token': { id: 'temporary-id', role: 'ADMIN', isActive: true, mustChangePassword: true },
};
const sessions = { findActiveSession: async token => users[token] ? { userId: users[token].id, app: users[token].role === 'ADMIN' ? 'ADMIN_WEB' : 'COURIER_APP', user: users[token] } : null };
const req = { headers: process.env.AUTH_TOKEN ? { authorization: 'Bearer ' + process.env.AUTH_TOKEN } : {} };
const context = { getHandler: () => handler, getClass: () => class TestController {}, switchToHttp: () => ({ getRequest: () => req }) };
(async () => {
  try {
    const allowed = await new AuthGuard(new Reflector(), sessions).canActivate(context);
    console.log(JSON.stringify({ allowed: Boolean(allowed), userId: req.user?.id }));
  } catch (error) {
    console.log(JSON.stringify({ allowed: false, status: error.getStatus?.() ?? 500, code: error.getResponse?.().code }));
  }
})().catch(error => { console.error(error); process.exitCode = 1; });
`;
  const run = spawnSync('node', ['-e', script], {
    cwd: join(__dirname, '../..'),
    env: { ...process.env, PERMISSION: permission, AUTH_TOKEN: token ?? '' },
    encoding: 'utf8',
    timeout: 10000,
  });
  if (run.status !== 0) throw new Error(`AuthGuard subprocess exited ${run.status}: ${run.stderr}`);
  return JSON.parse(run.stdout.trim()) as GuardResult;
}

describe('compiled AuthGuard', () => {
  it('denies a handler with no permission declaration even with a token', () => {
    expect(guardCase('none', 'admin-token')).toMatchObject({ allowed: false, status: 403 });
  });

  it('allows a public handler without a token', () => {
    expect(guardCase('public')).toEqual({ allowed: true });
  });

  it('requires a valid session for an authenticated handler and attaches its user', () => {
    expect(guardCase('authenticated')).toMatchObject({ allowed: false, status: 401 });
    expect(guardCase('authenticated', 'admin-token')).toEqual({ allowed: true, userId: 'admin-id' });
  });

  it('checks the declared role', () => {
    expect(guardCase('admin', 'courier-token')).toMatchObject({ allowed: false, status: 403 });
    expect(guardCase('admin', 'admin-token')).toEqual({ allowed: true, userId: 'admin-id' });
  });

  it('blocks a temporary password except where explicitly allowed', () => {
    for (const permission of ['authenticated', 'admin'] as const) {
      expect(guardCase(permission, 'temporary-token')).toEqual({
        allowed: false,
        status: 403,
        code: 'PASSWORD_CHANGE_REQUIRED',
      });
    }
    expect(guardCase('temporary-allowed', 'temporary-token')).toEqual({
      allowed: true,
      userId: 'temporary-id',
    });
  });

  it('rejects unknown and malformed tokens', () => {
    expect(guardCase('authenticated', 'fake-token')).toMatchObject({ allowed: false, status: 401 });
    expect(guardCase('authenticated', 'bad token!')).toMatchObject({ allowed: false, status: 401 });
  });

  it('keeps GET /health public', async () => {
    const server = await startServer();
    try {
      const response = await request(server.url).get('/health');
      expect(response.status).toBe(200);
      expect(response.body).toEqual({ status: 'ok', version: '0.1.0', database: 'up' });
    } finally {
      await server.stop();
    }
  });
});
