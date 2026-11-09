import { mkdtempSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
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
    });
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
