import { type CanActivate, type ExecutionContext, Injectable } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { ApiError } from '../common/api-error';
import type { User } from '../generated/prisma/client';
import { ALLOW_TEMPORARY_PASSWORD_KEY, PERMISSION_KEY, type Permission } from './decorators';
import { SessionService } from './session.service';

export interface AuthenticatedRequest {
  headers: Record<string, string | undefined>;
  user?: User;
  sessionToken?: string;
}

const forbidden = () => new ApiError(403, 'FORBIDDEN', 'Bạn không có quyền thực hiện thao tác này');
const unauthenticated = () => new ApiError(401, 'UNAUTHENTICATED', 'Vui lòng đăng nhập');

/** Mặc định từ chối: handler không khai báo quyền luôn bị chặn. */
@Injectable()
export class AuthGuard implements CanActivate {
  constructor(
    private readonly reflector: Reflector,
    private readonly sessions: SessionService,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const targets = [context.getHandler(), context.getClass()];
    const permission = this.reflector.getAllAndOverride<Permission | undefined>(PERMISSION_KEY, targets);
    if (!permission) throw forbidden();
    if (permission.type === 'public') return true;

    const request = context.switchToHttp().getRequest<AuthenticatedRequest>();
    const token = /^Bearer (\S+)$/.exec(request.headers.authorization ?? '')?.[1];
    if (!token) throw unauthenticated();

    const session = await this.sessions.findActiveSession(token);
    if (!session) throw unauthenticated();

    request.user = session.user;
    request.sessionToken = token;

    if (permission.type === 'roles' && !permission.roles.includes(session.user.role)) throw forbidden();

    const allowsTemporary = this.reflector.getAllAndOverride<boolean>(ALLOW_TEMPORARY_PASSWORD_KEY, targets);
    if (session.user.mustChangePassword && !allowsTemporary) {
      throw new ApiError(403, 'PASSWORD_CHANGE_REQUIRED', 'Bạn cần đổi mật khẩu trước khi tiếp tục');
    }
    return true;
  }
}
