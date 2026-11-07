import type { User } from '../../generated/prisma/client';

export interface UserResponse {
  id: string;
  fullName: string;
  phone: string;
  role: User['role'];
  isActive: boolean;
  mustChangePassword: boolean;
}

/** Danh sách trường công khai. Không bao giờ trả dữ liệu băm hay bộ đếm đăng nhập. */
export function toUserResponse(user: User): UserResponse {
  return {
    id: user.id,
    fullName: user.fullName,
    phone: user.phone,
    role: user.role,
    isActive: user.isActive,
    mustChangePassword: user.mustChangePassword,
  };
}
