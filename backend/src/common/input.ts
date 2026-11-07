import { ApiError } from './api-error';

/** Đọc dữ liệu vào từ body JSON. Sai kiểu thì báo 400 với lời nhắn tiếng Việt. */
export const invalidInput = (message: string) => new ApiError(400, 'VALIDATION_ERROR', message);

export const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export function asObject(value: unknown): Record<string, unknown> {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) throw invalidInput('Dữ liệu không hợp lệ');
  return value as Record<string, unknown>;
}

export function requiredText(value: unknown, label: string): string {
  if (typeof value !== 'string' || !value.trim()) throw invalidInput(`${label} không được để trống`);
  return value.trim();
}

export function optionalText(value: unknown, label: string): string {
  if (value === undefined || value === null) return '';
  if (typeof value !== 'string') throw invalidInput(`${label} không hợp lệ`);
  return value.trim();
}

/** Tiền là số nguyên VND, không âm. */
export function money(value: unknown, label: string): number {
  if (typeof value !== 'number' || !Number.isSafeInteger(value) || value < 0) {
    throw invalidInput(`${label} phải là số nguyên không âm`);
  }
  return value;
}

export function positiveInteger(value: unknown, label: string): number {
  if (typeof value !== 'number' || !Number.isSafeInteger(value) || value < 1) {
    throw invalidInput(`${label} phải là số nguyên từ 1`);
  }
  return value;
}

export function optionalBoolean(value: unknown, label: string): boolean | undefined {
  if (value === undefined) return undefined;
  if (typeof value !== 'boolean') throw invalidInput(`${label} không hợp lệ`);
  return value;
}
