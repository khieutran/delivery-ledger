import type { PushMessage } from './messages';

export const PUSH_SENDER = 'PUSH_SENDER';

export interface SendResult {
  /** Số máy đã nhận. */
  delivered: number;
  /** Token không còn hợp lệ, cần xóa khỏi `devices`. */
  deadTokens: string[];
  /** Lỗi tạm thời (mạng, máy chủ Google), gộp thành một dòng. */
  error?: string;
}

export interface PushSender {
  /** Bộ gửi giả: chỉ ghi lại, không gửi thật. */
  readonly fake: boolean;
  send(tokens: string[], message: PushMessage): Promise<SendResult>;
}
