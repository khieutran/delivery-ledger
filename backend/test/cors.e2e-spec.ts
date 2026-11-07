import request from 'supertest';
import { startServer } from './start-server';

describe('CORS_ORIGINS', () => {
  let server: Awaited<ReturnType<typeof startServer>>;

  beforeAll(async () => {
    server = await startServer();
  });

  afterAll(async () => server?.stop());

  it('allows the configured origin', async () => {
    const response = await request(server.url)
      .get('/health')
      .set('Origin', 'http://localhost:8090');
    expect(response.headers['access-control-allow-origin']).toBe('http://localhost:8090');
  });

  it('does not allow an unknown origin', async () => {
    const response = await request(server.url)
      .get('/health')
      .set('Origin', 'http://unknown.invalid');
    expect(response.headers['access-control-allow-origin']).toBeUndefined();
  });
});
