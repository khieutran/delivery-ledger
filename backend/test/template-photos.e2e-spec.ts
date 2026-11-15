import { readdirSync } from 'node:fs';
import { startServer } from './start-server';
import { apiCaller, clearAuthTestData, clearOrderTestData, createAuthUser, loginToken } from './support/api';

// Ảnh và các bước của mẫu bày trí (specs/013 US2, FR-006, FR-007, contracts/api.md).
const JPEG = Buffer.concat([Buffer.from([0xff, 0xd8, 0xff, 0xe0]), Buffer.alloc(64, 7), Buffer.from([0xff, 0xd9])]);
const PNG = Buffer.concat([Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]), Buffer.alloc(64, 3)]);
const MAX = 3 * 1024 * 1024;

describe('template photos and steps (specs/013 US2)', () => {
  let server: Awaited<ReturnType<typeof startServer>>;
  let adminToken = '';
  let courierToken = '';
  let admin: ReturnType<typeof apiCaller>;
  let templateId = '';

  const upload = (id: string, body: Buffer, type: string, token = adminToken) =>
    fetch(`${server.url}/templates/${id}/photos`, {
      method: 'POST',
      headers: { authorization: `Bearer ${token}`, 'content-type': type },
      body,
    }).then(async (response) => ({
      status: response.status,
      // eslint-disable-next-line @typescript-eslint/no-explicit-any
      body: (await response.json().catch(() => null)) as any,
    }));

  const files = () => readdirSync(server.uploadDir).filter((name) => /\.(jpg|png)$/.test(name));

  beforeAll(async () => {
    server = await startServer();
    admin = apiCaller(server.url, () => adminToken);
  });
  afterAll(async () => {
    await clearOrderTestData();
    await server?.stop();
  });
  beforeEach(async () => {
    await clearOrderTestData();
    await clearAuthTestData();
    await createAuthUser({ phone: '0900000761', role: 'ADMIN' });
    await createAuthUser({ phone: '0900000762', role: 'COURIER' });
    adminToken = await loginToken(server.url, '0900000761', 'ADMIN_WEB');
    courierToken = await loginToken(server.url, '0900000762', 'COURIER_APP');
    templateId = (await admin('POST', '/templates', { name: 'Cúng xe mới' })).body.id;
  });

  it('uploads JPEG and PNG as raw bodies and lists them in order', async () => {
    const before = files().length;
    const jpeg = await upload(templateId, JPEG, 'image/jpeg');
    expect(jpeg.status).toBe(201);
    expect(jpeg.body).toMatchObject({ contentType: 'image/jpeg', sizeBytes: JPEG.length });
    const png = await upload(templateId, PNG, 'image/png');
    expect(png.status).toBe(201);
    expect(png.body.contentType).toBe('image/png');

    const list = await admin('GET', '/templates');
    expect(list.body[0].photos.map((photo: { id: string }) => photo.id)).toEqual([jpeg.body.id, png.body.id]);
    expect(files()).toHaveLength(before + 2);
  });

  it('serves the photo bytes with the stored type to the manager and the courier', async () => {
    const png = await upload(templateId, PNG, 'image/png');
    for (const token of [adminToken, courierToken]) {
      const response = await fetch(`${server.url}/template-photos/${png.body.id}`, {
        headers: { authorization: `Bearer ${token}` },
      });
      expect(response.status).toBe(200);
      expect(response.headers.get('content-type')).toBe('image/png');
      expect(response.headers.get('cache-control')).toBe('private, max-age=604800');
      expect(Buffer.from(await response.arrayBuffer())).toEqual(PNG);
    }
  });

  it('rejects bad photos: wrong signature, empty, too large, the seventh photo, unknown template', async () => {
    expect((await upload(templateId, PNG, 'image/jpeg')).body.code).toBe('PHOTO_INVALID');
    expect((await upload(templateId, Buffer.from('not an image'), 'image/png')).body.code).toBe('PHOTO_INVALID');
    expect((await upload(templateId, Buffer.alloc(0), 'image/jpeg')).status).toBe(400);
    const big = Buffer.concat([Buffer.from([0xff, 0xd8, 0xff, 0xe0]), Buffer.alloc(MAX - 5, 1), Buffer.from([0xff, 0xd9])]);
    const tooLarge = await upload(templateId, big, 'image/jpeg');
    expect(tooLarge.status).toBe(413);
    expect(tooLarge.body.code).toBe('PHOTO_TOO_LARGE');

    for (let i = 0; i < 6; i++) expect((await upload(templateId, JPEG, 'image/jpeg')).status).toBe(201);
    const seventh = await upload(templateId, JPEG, 'image/jpeg');
    expect(seventh.status).toBe(409);
    expect(seventh.body.code).toBe('PHOTO_LIMIT');

    expect((await upload('00000000-0000-0000-0000-000000000000', JPEG, 'image/jpeg')).status).toBe(404);
  });

  it('deletes a photo and its file; reorders with photoOrder', async () => {
    const first = (await upload(templateId, JPEG, 'image/jpeg')).body.id;
    const second = (await upload(templateId, PNG, 'image/png')).body.id;
    const third = (await upload(templateId, JPEG, 'image/jpeg')).body.id;

    const reordered = await admin('PATCH', `/templates/${templateId}`, { photoOrder: [third, first, second] });
    expect(reordered.status).toBe(200);
    expect(reordered.body.photos.map((photo: { id: string }) => photo.id)).toEqual([third, first, second]);
    expect((await admin('PATCH', `/templates/${templateId}`, { photoOrder: [third, first] })).status).toBe(400);
    expect(
      (await admin('PATCH', `/templates/${templateId}`, { photoOrder: [third, first, '00000000-0000-0000-0000-000000000000'] }))
        .status,
    ).toBe(400);

    const before = files().length;
    const deleted = await admin('DELETE', `/templates/${templateId}/photos/${first}`);
    expect(deleted.status).toBe(204);
    expect(files()).toHaveLength(before - 1);
    const response = await fetch(`${server.url}/template-photos/${first}`, { headers: { authorization: `Bearer ${adminToken}` } });
    expect(response.status).toBe(404);
  });

  it('saves steps: trims, drops empty ones, max 20, each 1–300 characters', async () => {
    const saved = await admin('PATCH', `/templates/${templateId}`, {
      steps: ['  Trải khăn đỏ lên bàn ', '', 'Mâm trái cây ở giữa'],
    });
    expect(saved.status).toBe(200);
    expect(saved.body.steps).toEqual(['Trải khăn đỏ lên bàn', 'Mâm trái cây ở giữa']);
    expect((await admin('GET', '/templates')).body[0].steps).toHaveLength(2);

    const many = Array.from({ length: 21 }, (_, i) => `Bước ${i + 1}`);
    expect((await admin('PATCH', `/templates/${templateId}`, { steps: many })).status).toBe(400);
    expect((await admin('PATCH', `/templates/${templateId}`, { steps: ['x'.repeat(301)] })).status).toBe(400);
    expect((await admin('POST', '/templates', { name: 'Mẫu Có Bước', steps: ['Bước một'] })).body.steps).toEqual([
      'Bước một',
    ]);
  });
});
