export interface AppConfig {
  databaseUrl: string;
  port: number;
  appEnv: string;
  corsOrigins: string[];
}

export const APP_CONFIG = 'APP_CONFIG';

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
  };
}
