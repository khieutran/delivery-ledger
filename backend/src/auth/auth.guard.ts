import { type CanActivate, type ExecutionContext, Injectable } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { ApiError } from '../common/api-error';
import type { User } from '../generated/prisma/client';
import { PERMISSION_KEY, type Permission } from './decorators';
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
    const permission = this.reflector.getAllAndOverride<Permission | undefined>(PERMISSION_KEY, [
      context.getHandler(),
      context.getClass(),
    ]);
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
    return true;
  }
}
