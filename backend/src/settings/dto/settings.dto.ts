import { ApiError } from '../../common/api-error';
import { asObject, invalidInput } from '../../common/input';
import type { CompanySettings } from '../../generated/prisma/client';
import { bankName } from '../banks';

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
  /** Tài khoản nhận chuyển khoản; không gửi thì giữ, gửi ba chuỗi rỗng để xóa (specs/011). */
  bankBin?: string;
  bankAccount?: string;
  bankAccountName?: string;
  /** Số điện thoại công ty (specs/013 US5); không gửi thì giữ, rỗng là chưa có. */
  phone?: string;
}

const PHONE = /^0\d{9}$/;

/** Bỏ khoảng trắng, dấu chấm, gạch ngang rồi kiểm 10 chữ số bắt đầu bằng 0. */
function parsePhone(value: unknown): { phone?: string } {
  if (value === undefined) return {};
  const phone = typeof value === 'string' ? value.replace(/[\s.-]/g, '') : null;
  if (phone === '') return { phone: '' };
  if (phone === null || !PHONE.test(phone)) {
    throw new ApiError(400, 'VALIDATION_ERROR', 'Số điện thoại cần 10 chữ số, bắt đầu bằng 0', { field: 'phone' });
  }
  return { phone };
}

const ACCOUNT = /^\d{6,19}$/;
const ACCOUNT_NAME = /^[A-Z0-9 .,&-]{1,50}$/;

/** Ba trường tài khoản đi cùng nhau: cả ba rỗng (chưa cài) hoặc cả ba hợp lệ. */
function parseBank(input: Record<string, unknown>) {
  const { bankBin, bankAccount, bankAccountName } = input;
  if (bankBin === undefined && bankAccount === undefined && bankAccountName === undefined) return {};
  if (typeof bankBin !== 'string' || typeof bankAccount !== 'string' || typeof bankAccountName !== 'string') {
    throw invalidInput('Nhập đủ ngân hàng, số tài khoản và tên chủ tài khoản');
  }
  const bin = bankBin.trim();
  const account = bankAccount.trim();
  const name = bankAccountName.trim().replace(/\s+/g, ' ').toUpperCase();
  if (!bin && !account && !name) return { bankBin: '', bankAccount: '', bankAccountName: '' };
  if (!bankName(bin)) throw invalidInput('Ngân hàng không có trong danh sách hỗ trợ VietQR');
  if (!ACCOUNT.test(account)) throw invalidInput('Số tài khoản gồm 6 tới 19 chữ số');
  if (!ACCOUNT_NAME.test(name)) throw invalidInput('Tên chủ tài khoản viết không dấu, tối đa 50 ký tự');
  return { bankBin: bin, bankAccount: account, bankAccountName: name };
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
  return {
    name,
    address,
    nearMinutes: near,
    ...(late === undefined ? {} : { lateMinutes: late }),
    ...parseBank(input),
    ...parsePhone(input.phone),
  };
}

export function toSettingsResponse(settings: CompanySettings & { updatedBy: { id: string; fullName: string } | null }) {
  return {
    name: settings.name,
    address: settings.address,
    nearMinutes: settings.nearMinutes,
    lateMinutes: settings.lateMinutes,
    bankBin: settings.bankBin,
    bankAccount: settings.bankAccount,
    bankAccountName: settings.bankAccountName,
    phone: settings.phone,
    updatedAt: settings.updatedAt.toISOString(),
    updatedBy: settings.updatedBy ? { id: settings.updatedBy.id, fullName: settings.updatedBy.fullName } : null,
  };
}

/** Tài khoản nhận tiền cho app nhân viên vẽ VietQR; null khi chưa cài. */
export function toPaymentAccount(settings: Pick<CompanySettings, 'bankBin' | 'bankAccount' | 'bankAccountName'>) {
  const name = bankName(settings.bankBin);
  if (!name || !settings.bankAccount) return null;
  return {
    bankBin: settings.bankBin,
    bankName: name,
    bankAccount: settings.bankAccount,
    bankAccountName: settings.bankAccountName,
  };
}
