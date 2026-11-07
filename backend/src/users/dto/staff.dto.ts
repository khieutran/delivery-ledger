import { isValidPhone, normalizePhone } from '../../auth/validation';
import { ApiError } from '../../common/api-error';

export interface CreateStaffDto {
  fullName: string;
  phone: string;
}

export type UpdateStaffDto = Partial<CreateStaffDto>;

const invalid = () => new ApiError(400, 'VALIDATION_ERROR', 'Họ tên hoặc số điện thoại không hợp lệ');

function parseFullName(value: unknown): string {
  if (typeof value !== 'string' || !value.trim()) throw invalid();
  return value.trim();
}

function parsePhone(value: unknown): string {
  if (typeof value !== 'string') throw invalid();
  const phone = normalizePhone(value);
  if (!isValidPhone(phone)) throw invalid();
  return phone;
}

export function parseCreateStaffDto(body: unknown): CreateStaffDto {
  const { fullName, phone } = (body ?? {}) as Record<string, unknown>;
  return { fullName: parseFullName(fullName), phone: parsePhone(phone) };
}

export function parseUpdateStaffDto(body: unknown): UpdateStaffDto {
  const { fullName, phone } = (body ?? {}) as Record<string, unknown>;
  if (fullName === undefined && phone === undefined) throw invalid();
  return {
    ...(fullName === undefined ? {} : { fullName: parseFullName(fullName) }),
    ...(phone === undefined ? {} : { phone: parsePhone(phone) }),
  };
}
