import { ApiError } from '../../common/api-error';

export interface ChangePasswordDto {
  currentPassword: string;
  newPassword: string;
}

export function parseChangePasswordDto(body: unknown): ChangePasswordDto {
  const { currentPassword, newPassword } = (body ?? {}) as Record<string, unknown>;
  if (typeof currentPassword !== 'string' || typeof newPassword !== 'string') {
    throw new ApiError(400, 'VALIDATION_ERROR', 'Dữ liệu đổi mật khẩu không hợp lệ');
  }
  return { currentPassword, newPassword };
}
