import { readFileSync } from 'node:fs';
import { GoogleAuth } from 'google-auth-library';
import type { PushMessage } from './messages';
import type { PushSender, SendResult } from './push-sender';

type Fetch = (url: string, init?: RequestInit) => Promise<Response>;

const SCOPE = 'https://www.googleapis.com/auth/firebase.messaging';
/** Lỗi FCM cho biết token không dùng được nữa. */
const DEAD_TOKEN_ERRORS = new Set(['UNREGISTERED', 'INVALID_ARGUMENT']);

interface FcmError {
  error?: { status?: string; details?: { errorCode?: string }[] };
}

/** Gửi qua FCM HTTP v1, mỗi token một yêu cầu. */
export class FcmSender implements PushSender {
  readonly fake = false;

  constructor(
    private readonly projectId: string,
    private readonly accessToken: () => Promise<string>,
    private readonly fetchFn: Fetch = fetch,
  ) {}

  static fromCredentialsFile(file: string): FcmSender {
    const { project_id: projectId } = JSON.parse(readFileSync(file, 'utf8')) as { project_id: string };
    const auth = new GoogleAuth({ keyFile: file, scopes: [SCOPE] });
    return new FcmSender(projectId, async () => {
      const token = await auth.getAccessToken();
      if (!token) throw new Error('Không lấy được access token FCM');
      return token;
    });
  }

  async send(tokens: string[], message: PushMessage): Promise<SendResult> {
    const url = `https://fcm.googleapis.com/v1/projects/${this.projectId}/messages:send`;
    const deadTokens: string[] = [];
    const errors: string[] = [];
    let delivered = 0;
    for (const token of tokens) {
      try {
        const response = await this.fetchFn(url, {
          method: 'POST',
          headers: { authorization: `Bearer ${await this.accessToken()}`, 'content-type': 'application/json' },
          body: JSON.stringify({
            message: {
              token,
              notification: { title: message.title, body: message.body },
              data: { ...message.data, kind: message.kind },
              android: { priority: 'HIGH' },
            },
          }),
        });
        if (response.ok) {
          delivered++;
          continue;
        }
        const body = (await response.json().catch(() => ({}))) as FcmError;
        const code = body.error?.details?.find((detail) => detail.errorCode)?.errorCode ?? body.error?.status;
        if (code && DEAD_TOKEN_ERRORS.has(code)) deadTokens.push(token);
        else errors.push(code ?? `HTTP ${response.status}`);
      } catch (error) {
        errors.push(error instanceof Error ? error.message : String(error));
      }
    }
    return { delivered, deadTokens, error: errors.length ? errors.join('; ') : undefined };
  }
}
