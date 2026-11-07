import { randomInt } from 'node:crypto';

const MIN_PASSWORD_LENGTH = 8;
const TEMPORARY_PASSWORD_LENGTH = 12;
const TEMPORARY_PASSWORD_ALPHABET = 'abcdefghjkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789';

/** Trả lý do bằng tiếng Việt khi mật khẩu mới không đạt, null khi đạt. */
export function validatePassword(next: string, current: string, phone: string): string | null {
  if (next.length < MIN_PASSWORD_LENGTH) return `Mật khẩu phải có ít nhất ${MIN_PASSWORD_LENGTH} ký tự`;
  if (next === current) return 'Mật khẩu mới phải khác mật khẩu hiện tại';
  if (next === phone) return 'Mật khẩu không được trùng số điện thoại';
  return null;
}

export function normalizePhone(phone: string): string {
  return phone.replace(/[\s.-]/g, '');
}

export function isValidPhone(phone: string): boolean {
  return /^[0-9]{10}$/.test(phone);
}

export function generateTemporaryPassword(): string {
  let password = '';
  for (let index = 0; index < TEMPORARY_PASSWORD_LENGTH; index++) {
    password += TEMPORARY_PASSWORD_ALPHABET[randomInt(TEMPORARY_PASSWORD_ALPHABET.length)];
  }
  return password;
}
