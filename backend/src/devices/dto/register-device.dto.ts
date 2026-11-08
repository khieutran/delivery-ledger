import { invalidInput } from '../../common/input';
import type { device_platform } from '../../generated/prisma/client';

export interface RegisterDevice {
  token: string;
  platform: device_platform;
}

export function parseRegisterDevice(body: unknown): RegisterDevice {
  const { token, platform } = (body ?? {}) as Record<string, unknown>;
  if (typeof token !== 'string' || !token.trim() || token.length > 4096) throw invalidInput('Token thiết bị không hợp lệ');
  if (platform !== 'ANDROID' && platform !== 'IOS') throw invalidInput('Nền tảng phải là ANDROID hoặc IOS');
  return { token: token.trim(), platform };
}
