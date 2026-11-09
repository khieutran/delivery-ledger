import { spawnSync } from 'node:child_process';
import { join } from 'node:path';

type Route = { route: string; permission: string | null };

// Jest 29 không nạp được NestJS 12, nên quét route trên code đã biên dịch trong tiến trình con.
const script = `
require('reflect-metadata');
const { NestFactory, ModulesContainer } = require('@nestjs/core');
const { AppModule } = require('./dist/app.module.js');
const METHODS = ['GET', 'POST', 'PUT', 'DELETE', 'PATCH'];
(async () => {
  const app = await NestFactory.create(AppModule, { logger: false, abortOnError: false });
  const routes = [];
  for (const module of app.get(ModulesContainer).values()) {
    for (const { metatype } of module.controllers.values()) {
      const base = Reflect.getMetadata('path', metatype);
      for (const name of Object.getOwnPropertyNames(metatype.prototype)) {
        const handler = metatype.prototype[name];
        const path = name === 'constructor' ? undefined : Reflect.getMetadata('path', handler);
        if (path === undefined) continue;
        const method = METHODS[Reflect.getMetadata('method', handler)];
        const permission = Reflect.getMetadata('permission', handler) ?? Reflect.getMetadata('permission', metatype);
        const url = '/' + [base, path].filter(part => part && part !== '/').join('/');
        routes.push({ route: method + ' ' + url, permission: permission?.type ?? null });
      }
    }
  }
  console.log(JSON.stringify(routes));
  process.exit(0);
})().catch(error => { console.error(error); process.exit(1); });
`;

function routes(): Route[] {
  const run = spawnSync('node', ['-e', script], {
    cwd: join(__dirname, '..'),
    env: { ...process.env, DATABASE_URL: process.env.TEST_DATABASE_URL, PORT: '3000' },
    encoding: 'utf8',
    timeout: 20000,
  });
  if (run.status !== 0) throw new Error(`Route scan exited ${run.status}: ${run.stderr}`);
  return JSON.parse(run.stdout.trim().split('\n').pop() as string) as Route[];
}

describe('route permissions', () => {
  const scanned = routes();

  it('finds the known routes', () => {
    expect(scanned.map((route) => route.route)).toEqual(
      expect.arrayContaining([
        'GET /health',
        'POST /auth/login',
        'POST /auth/logout',
        'GET /me',
        'POST /me/password',
        'GET /staff',
        'POST /staff',
        'PATCH /staff/:id',
        'POST /staff/:id/lock',
        'POST /staff/:id/unlock',
        'POST /staff/:id/reset-password',
        'GET /orders/assignees',
        'POST /orders/assign',
        'POST /orders/unassign',
        'GET /me/orders',
        'GET /me/orders/:id',
        'POST /me/orders/:id/contacts',
        'POST /me/orders/:id/reject',
        'POST /me/devices',
        'DELETE /me/devices/:token',
        'GET /settings',
        'PUT /settings',
        'GET /me/route',
        'POST /me/route/confirm',
        'GET /routes',
        'POST /me/runs',
        'POST /me/runs/:id/points',
        'POST /me/runs/:id/arrive',
        'POST /me/runs/:id/cancel',
        'PATCH /me/runs/:id/km',
        'PATCH /runs/:id/km',
        'GET /runs/:id/photo',
      ]),
    );
  });

  it('declares a permission on every route', () => {
    expect(scanned.filter((route) => route.permission === null)).toEqual([]);
  });

  it('keeps only health and login public', () => {
    const open = scanned.filter((route) => route.permission === 'public').map((route) => route.route);
    expect(open.sort()).toEqual(['GET /health', 'POST /auth/login']);
  });
});
