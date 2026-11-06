import request from 'supertest';
import { startServer } from './start-server';

describe('GET /health', () => {
  let server: Awaited<ReturnType<typeof startServer>>;

  beforeAll(async () => {
    server = await startServer();
  });

  afterAll(async () => server?.stop());

  it('returns the exact public health contract without authentication', async () => {
    const response = await request(server.url).get('/health');
    expect(response.status).toBe(200);
    expect(response.body).toEqual({ status: 'ok', version: '0.1.0', database: 'up' });
    expect(Object.keys(response.body).sort()).toEqual(['database', 'status', 'version']);
  });
});
