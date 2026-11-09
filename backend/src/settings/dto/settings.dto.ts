import { asObject, invalidInput } from '../../common/input';
import type { CompanySettings } from '../../generated/prisma/client';

export const NEAR_MIN = 15;
export const NEAR_MAX = 240;

export interface SettingsInput {
  name: string;
  address: string;
  nearMinutes: number;
}

export function parseSettingsInput(body: unknown): SettingsInput {
  const input = asObject(body);
  const name = typeof input.name === 'string' ? input.name.trim() : input.name === undefined ? '' : null;
  if (name === null || name.length > 120) throw invalidInput('Tên công ty tối đa 120 ký tự');
  const address = typeof input.address === 'string' ? input.address.trim() : '';
  if (address.length < 3 || address.length > 300) throw invalidInput('Địa chỉ công ty từ 3 tới 300 ký tự');
  const near = input.nearMinutes;
  if (typeof near !== 'number' || !Number.isInteger(near) || near < NEAR_MIN || near > NEAR_MAX) {
    throw invalidInput(`Ngưỡng sát giờ từ ${NEAR_MIN} tới ${NEAR_MAX} phút`);
  }
  return { name, address, nearMinutes: near };
}

export function toSettingsResponse(settings: CompanySettings & { updatedBy: { id: string; fullName: string } | null }) {
  return {
    name: settings.name,
    address: settings.address,
    nearMinutes: settings.nearMinutes,
    updatedAt: settings.updatedAt.toISOString(),
    updatedBy: settings.updatedBy ? { id: settings.updatedBy.id, fullName: settings.updatedBy.fullName } : null,
  };
}
