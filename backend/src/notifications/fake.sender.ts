import type { PushSender, SendResult } from './push-sender';

/** Dùng khi máy không có khóa Firebase (CI, máy khác) và trong test: coi như mọi máy đã nhận. */
export class FakeSender implements PushSender {
  readonly fake = true;

  async send(tokens: string[]): Promise<SendResult> {
    return { delivered: tokens.length, deadTokens: [] };
  }
}
