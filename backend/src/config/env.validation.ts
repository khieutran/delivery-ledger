import { accessSync, constants } from 'node:fs';
import { resolve } from 'node:path';

/** Cách gửi thông báo đẩy: FCM thật khi có khóa, bản giả chỉ ghi lại khi không có. */
export type PushConfig = { driver: 'fcm'; credentialsFile: string } | { driver: 'fake' };

export interface AppConfig {
  databaseUrl: string;
  port: number;
  appEnv: string;
  corsOrigins: string[];
  push: PushConfig;
  /** Thư mục lưu ảnh tới nơi; ngoài git, trong Docker là volume `uploads`. */
  uploadDir: string;
  /** Giờ cố định cho phần lịch làm việc, chỉ dùng trong e2e (specs/014 research R12); null là giờ thật. */
  scheduleFakeNow: Date | null;
  /** Nhắc đăng ký lịch 08:00 Chủ nhật; `SCHEDULE_REMINDERS=off` tắt (máy chủ e2e mặc định tắt). */
  scheduleReminders: boolean;
}

export const APP_CONFIG = 'APP_CONFIG';

function readable(file: string | undefined): file is string {
  if (!file?.trim()) return false;
  try {
    accessSync(file, constants.R_OK);
    return true;
  } catch {
    return false;
  }
}

function pushConfig(source: Record<string, string | undefined>): PushConfig {
  const driver = source.PUSH_DRIVER?.trim();
  const file = source.FIREBASE_CREDENTIALS_FILE?.trim();
  if (driver && driver !== 'fcm' && driver !== 'fake') {
    throw new Error('Invalid environment variable: PUSH_DRIVER');
  }
  if (driver === 'fake') return { driver: 'fake' };
  if (readable(file)) return { driver: 'fcm', credentialsFile: file };
  if (driver === 'fcm') {
    throw new Error('PUSH_DRIVER=fcm needs a readable FIREBASE_CREDENTIALS_FILE');
  }
  return { driver: 'fake' };
}

function scheduleFakeNow(source: Record<string, string | undefined>): Date | null {
  const value = source.SCHEDULE_FAKE_NOW?.trim();
  if (!value) return null;
  if (source.APP_ENV?.trim() === 'production') {
    throw new Error('SCHEDULE_FAKE_NOW is not allowed in production');
  }
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) throw new Error('Invalid environment variable: SCHEDULE_FAKE_NOW');
  return date;
}

function scheduleReminders(source: Record<string, string | undefined>): boolean {
  const value = source.SCHEDULE_REMINDERS?.trim();
  if (!value || value === 'on') return true;
  if (value === 'off') return false;
  throw new Error('Invalid environment variable: SCHEDULE_REMINDERS');
}

export function validateEnv(source: Record<string, string | undefined>): AppConfig {
  const required = ['DATABASE_URL', 'PORT', 'APP_ENV', 'CORS_ORIGINS'] as const;
  for (const name of required) {
    if (!source[name]?.trim()) {
      throw new Error(`Missing required environment variable: ${name}`);
    }
  }

  const port = Number(source.PORT);
  if (!Number.isInteger(port) || port < 1 || port > 65535) {
    throw new Error('Invalid environment variable: PORT');
  }

  return {
    databaseUrl: source.DATABASE_URL!,
    port,
    appEnv: source.APP_ENV!,
    corsOrigins: source.CORS_ORIGINS!.split(',').map((origin) => origin.trim()),
    push: pushConfig(source),
    uploadDir: resolve(source.UPLOAD_DIR?.trim() || 'uploads'),
    scheduleFakeNow: scheduleFakeNow(source),
    scheduleReminders: scheduleReminders(source),
  };
}
