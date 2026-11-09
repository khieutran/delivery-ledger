import { FcmSender } from './fcm.sender';
import type { PushMessage } from './messages';

const message: PushMessage = {
  kind: 'ORDER_CHANGED',
  title: 'Đơn DH000001 đổi thông tin',
  body: 'Ngày giờ hoặc địa chỉ mới, mở để xem',
  data: { route: 'order/o1', orderId: 'o1' },
};

function response(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), { status, headers: { 'content-type': 'application/json' } });
}

describe('FcmSender', () => {
  it('posts one HTTP v1 message per token with the access token', async () => {
    const calls: { url: string; init: RequestInit }[] = [];
    const sender = new FcmSender('so-giao-hang-dev', async () => 'access-1', async (url, init) => {
      calls.push({ url: String(url), init: init! });
      return response(200, { name: 'projects/so-giao-hang-dev/messages/1' });
    });

    const result = await sender.send(['token-a', 'token-b'], message);

    expect(result).toEqual({ delivered: 2, deadTokens: [], error: undefined });
    expect(calls).toHaveLength(2);
    expect(calls[0].url).toBe('https://fcm.googleapis.com/v1/projects/so-giao-hang-dev/messages:send');
    expect((calls[0].init.headers as Record<string, string>).authorization).toBe('Bearer access-1');
    expect(JSON.parse(calls[0].init.body as string)).toEqual({
      message: {
        token: 'token-a',
        notification: { title: message.title, body: message.body },
        data: { ...message.data, kind: 'ORDER_CHANGED' },
        android: { priority: 'HIGH' },
      },
    });
  });

  it('reports unregistered and invalid tokens as dead', async () => {
    const sender = new FcmSender('p', async () => 't', async (_url, init) => {
      const token = (JSON.parse(init!.body as string) as { message: { token: string } }).message.token;
      if (token === 'gone') {
        return response(404, { error: { status: 'NOT_FOUND', details: [{ errorCode: 'UNREGISTERED' }] } });
      }
      if (token === 'bad') return response(400, { error: { status: 'INVALID_ARGUMENT' } });
      return response(200, {});
    });

    expect(await sender.send(['ok', 'gone', 'bad'], message)).toEqual({
      delivered: 1,
      deadTokens: ['gone', 'bad'],
      error: undefined,
    });
  });

  it('keeps tokens and reports an error when the network or server fails', async () => {
    let attempt = 0;
    const sender = new FcmSender('p', async () => 't', async () => {
      attempt++;
      if (attempt === 1) throw new Error('socket hang up');
      return response(503, { error: { status: 'UNAVAILABLE' } });
    });

    expect(await sender.send(['a', 'b'], message)).toEqual({
      delivered: 0,
      deadTokens: [],
      error: 'socket hang up; UNAVAILABLE',
    });
  });
});
