import { ApiError } from '../../common/api-error';
import type { client_app } from '../../generated/prisma/client';

export interface LoginDto {
  phone: string;
  password: string;
  app: client_app;
}

export function parseLoginDto(body: unknown): LoginDto {
  const { phone, password, app } = (body ?? {}) as Record<string, unknown>;
  const validApp = app === 'ADMIN_WEB' || app === 'COURIER_APP';
  if (typeof phone !== 'string' || !phone || typeof password !== 'string' || !password || !validApp) {
    throw new ApiError(400, 'VALIDATION_ERROR', 'Dữ liệu đăng nhập không hợp lệ');
  }
  return { phone, password, app };
}
