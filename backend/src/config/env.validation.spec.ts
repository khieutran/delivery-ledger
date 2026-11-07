import { validateEnv } from './env.validation';

const valid = {
  DATABASE_URL: 'postgresql://example:example@localhost:5432/example',
  PORT: '3000',
  APP_ENV: 'development',
  CORS_ORIGINS: 'http://localhost:8080',
};

describe('validateEnv', () => {
  it('accepts all required values and parses the port and origins', () => {
    expect(validateEnv(valid)).toEqual({
      databaseUrl: valid.DATABASE_URL,
      port: 3000,
      appEnv: 'development',
      corsOrigins: ['http://localhost:8080'],
    });
  });

  for (const name of Object.keys(valid)) {
    it(`names missing ${name}`, () => {
      expect(() => validateEnv({ ...valid, [name]: '' })).toThrow(name);
    });
  }
});
