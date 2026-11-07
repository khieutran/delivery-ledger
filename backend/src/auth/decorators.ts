import { SetMetadata } from '@nestjs/common';
import type { user_role } from '../generated/prisma/client';

export const PERMISSION_KEY = 'permission';
export const ALLOW_TEMPORARY_PASSWORD_KEY = 'allowTemporaryPassword';

export type Permission =
  | { type: 'public' }
  | { type: 'authenticated' }
  | { type: 'roles'; roles: user_role[] };

/** Mỗi handler phải có đúng một khai báo quyền, nếu không sẽ bị từ chối. */
export const Public = () => SetMetadata(PERMISSION_KEY, { type: 'public' } satisfies Permission);
export const Authenticated = () =>
  SetMetadata(PERMISSION_KEY, { type: 'authenticated' } satisfies Permission);
export const Roles = (...roles: user_role[]) =>
  SetMetadata(PERMISSION_KEY, { type: 'roles', roles } satisfies Permission);
export const AllowTemporaryPassword = () => SetMetadata(ALLOW_TEMPORARY_PASSWORD_KEY, true);
