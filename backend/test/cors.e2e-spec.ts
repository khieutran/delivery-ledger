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

  it.each(['PATCH', 'POST', 'PUT'])('allows a %s preflight with the authorization header', async (method) => {
    const response = await request(server.url)
      .options('/me')
      .set('Origin', 'http://localhost:8090')
      .set('Access-Control-Request-Method', method)
      .set('Access-Control-Request-Headers', 'authorization,content-type');
    expect(response.status).toBe(204);
    expect(response.headers['access-control-allow-origin']).toBe('http://localhost:8090');
    expect(response.headers['access-control-allow-methods']).toContain(method);
    expect(response.headers['access-control-allow-headers'].toLowerCase()).toContain('authorization');
  });

  it('does not reflect arbitrary request headers', async () => {
    const response = await request(server.url)
      .options('/me')
      .set('Origin', 'http://localhost:8090')
      .set('Access-Control-Request-Method', 'GET')
      .set('Access-Control-Request-Headers', 'x-not-allowed');
    expect(response.headers['access-control-allow-headers'] ?? '').not.toContain('x-not-allowed');
  });

  it('does not allow an unknown origin', async () => {
    const response = await request(server.url)
      .get('/health')
      .set('Origin', 'http://unknown.invalid');
    expect(response.headers['access-control-allow-origin']).toBeUndefined();
  });
});
