import { mkdtempSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { validateEnv } from './env.validation';

const valid = {
  DATABASE_URL: 'postgresql://example:example@localhost:5432/example',
  PORT: '3000',
  APP_ENV: 'development',
  CORS_ORIGINS: 'http://localhost:8080',
};

function credentialsFile(): string {
  const file = join(mkdtempSync(join(tmpdir(), 'push-')), 'key.json');
  writeFileSync(file, '{}');
  return file;
}

describe('validateEnv', () => {
  it('accepts all required values and parses the port and origins', () => {
    expect(validateEnv(valid)).toEqual({
      databaseUrl: valid.DATABASE_URL,
      port: 3000,
      appEnv: 'development',
      corsOrigins: ['http://localhost:8080'],
      push: { driver: 'fake' },
      uploadDir: resolve('uploads'),
      scheduleFakeNow: null,
      scheduleReminders: true,
    });
  });

  describe('SCHEDULE_FAKE_NOW (specs/014 research R12)', () => {
    it('reads a fixed time for e2e', () => {
      expect(validateEnv({ ...valid, APP_ENV: 'test', SCHEDULE_FAKE_NOW: '2026-11-15T01:00:00.000Z' }).scheduleFakeNow)
        .toEqual(new Date('2026-11-15T01:00:00.000Z'));
    });

    it('rejects an unreadable time', () => {
      expect(() => validateEnv({ ...valid, SCHEDULE_FAKE_NOW: 'chủ nhật' })).toThrow('SCHEDULE_FAKE_NOW');
    });

    it('is refused in production', () => {
      expect(() => validateEnv({ ...valid, APP_ENV: 'production', SCHEDULE_FAKE_NOW: '2026-11-15T01:00:00.000Z' }))
        .toThrow('SCHEDULE_FAKE_NOW');
    });
  });

  it('SCHEDULE_REMINDERS=off turns the Sunday reminder off (e2e servers), anything else is on', () => {
    expect(validateEnv({ ...valid, SCHEDULE_REMINDERS: 'off' }).scheduleReminders).toBe(false);
    expect(validateEnv({ ...valid, SCHEDULE_REMINDERS: 'on' }).scheduleReminders).toBe(true);
    expect(() => validateEnv({ ...valid, SCHEDULE_REMINDERS: 'tắt' })).toThrow('SCHEDULE_REMINDERS');
  });

  it('resolves UPLOAD_DIR to an absolute folder for arrival photos', () => {
    expect(validateEnv({ ...valid, UPLOAD_DIR: '/data/uploads' }).uploadDir).toBe('/data/uploads');
    expect(validateEnv({ ...valid, UPLOAD_DIR: 'tmp/photos' }).uploadDir).toBe(resolve('tmp/photos'));
  });

  for (const name of Object.keys(valid)) {
    it(`names missing ${name}`, () => {
      expect(() => validateEnv({ ...valid, [name]: '' })).toThrow(name);
    });
  }

  describe('push', () => {
    it('uses FCM when the credentials file exists and no driver is given', () => {
      const file = credentialsFile();
      expect(validateEnv({ ...valid, FIREBASE_CREDENTIALS_FILE: file }).push).toEqual({
        driver: 'fcm',
        credentialsFile: file,
      });
    });

    it('falls back to the fake sender when the credentials file is missing', () => {
      expect(validateEnv({ ...valid, FIREBASE_CREDENTIALS_FILE: '/nope/key.json' }).push).toEqual({ driver: 'fake' });
    });

    it('respects PUSH_DRIVER=fake even with credentials', () => {
      const file = credentialsFile();
      expect(validateEnv({ ...valid, FIREBASE_CREDENTIALS_FILE: file, PUSH_DRIVER: 'fake' }).push).toEqual({
        driver: 'fake',
      });
    });

    it('rejects PUSH_DRIVER=fcm without a readable credentials file', () => {
      expect(() => validateEnv({ ...valid, PUSH_DRIVER: 'fcm' })).toThrow('FIREBASE_CREDENTIALS_FILE');
    });

    it('rejects an unknown driver', () => {
      expect(() => validateEnv({ ...valid, PUSH_DRIVER: 'sms' })).toThrow('PUSH_DRIVER');
    });
  });
});
