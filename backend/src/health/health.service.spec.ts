import { spawnSync } from 'node:child_process';
import { join } from 'node:path';

describe('HealthService', () => {
  it('signals 503 with database down when the database query fails', () => {
    const probe = `
      const { HealthService } = require('./dist/health/health.service.js');
      const database = { $queryRaw: async () => { throw new Error('database offline'); } };
      new HealthService(database).check().then(
        () => console.log(JSON.stringify({ unexpected: 'success' })),
        (error) => console.log(JSON.stringify({
          status: error.getStatus(), response: error.getResponse(),
        })),
      );
    `;
    const result = spawnSync(process.execPath, ['-e', probe], {
      cwd: join(__dirname, '../..'),
      encoding: 'utf8',
    });
    expect(result.status).toBe(0);
    expect(JSON.parse(result.stdout)).toEqual({
      status: 503,
      response: { status: 'error', version: '0.1.0', database: 'down' },
    });
  });
});
