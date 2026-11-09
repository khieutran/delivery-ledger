import { asObject, invalidInput } from '../../common/input';
import type { CompanySettings } from '../../generated/prisma/client';

export const NEAR_MIN = 15;
export const NEAR_MAX = 240;
export const LATE_MIN = 10;
export const LATE_MAX = 120;

export interface SettingsInput {
  name: string;
  address: string;
  nearMinutes: number;
  /** Không gửi thì giữ giá trị cũ (app quản lý bản cũ chưa có ô này). */
  lateMinutes?: number;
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
  const late = input.lateMinutes;
  if (late !== undefined && (typeof late !== 'number' || !Number.isInteger(late) || late < LATE_MIN || late > LATE_MAX)) {
    throw invalidInput(`Cảnh báo trễ từ ${LATE_MIN} tới ${LATE_MAX} phút trước giờ hẹn`);
  }
  return { name, address, nearMinutes: near, ...(late === undefined ? {} : { lateMinutes: late }) };
}

export function toSettingsResponse(settings: CompanySettings & { updatedBy: { id: string; fullName: string } | null }) {
  return {
    name: settings.name,
    address: settings.address,
    nearMinutes: settings.nearMinutes,
    lateMinutes: settings.lateMinutes,
    updatedAt: settings.updatedAt.toISOString(),
    updatedBy: settings.updatedBy ? { id: settings.updatedBy.id, fullName: settings.updatedBy.fullName } : null,
  };
}
