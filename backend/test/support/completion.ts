import { randomUUID } from 'node:crypto';

/** Ảnh JPEG nhỏ hợp lệ cho test (đầu FF D8 FF, đuôi FF D9). */
export const JPEG = Buffer.concat([Buffer.from([0xff, 0xd8, 0xff, 0xdb]), Buffer.alloc(64, 7), Buffer.from([0xff, 0xd9])]);

export type Caller = (method: string, path: string, body?: unknown) => Promise<{ status: number; body: any }>; // eslint-disable-line @typescript-eslint/no-explicit-any

export const photoBody = (kind: string, id: string = randomUUID(), data: Buffer = JPEG) => ({
  id,
  kind,
  data: data.toString('base64'),
  takenAt: new Date().toISOString(),
  lat: 10.77,
  lng: 106.7,
  accuracy: 8,
});

/** Gửi ba ảnh bắt buộc (và ảnh thêm nếu có); trả mã ảnh theo thứ tự gửi. */
export async function uploadReport(call: Caller, orderId: string, kinds = ['BEFORE', 'AFTER', 'OVERVIEW']): Promise<string[]> {
  const ids: string[] = [];
  for (const kind of kinds) {
    const body = photoBody(kind);
    const response = await call('POST', `/me/orders/${orderId}/photos`, body);
    if (response.status !== 201) throw new Error(`upload ${kind} → ${response.status} ${JSON.stringify(response.body)}`);
    ids.push(body.id);
  }
  return ids;
}

export const completeBody = (photoIds: string[], overrides: Record<string, unknown> = {}) => ({
  id: randomUUID(),
  completedAt: new Date().toISOString(),
  photoIds,
  method: 'CASH',
  cashVnd: 1000000,
  ...overrides,
});
