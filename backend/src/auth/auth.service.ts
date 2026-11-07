import { Injectable } from '@nestjs/common';
import { randomBytes } from 'node:crypto';
import { ApiError } from '../common/api-error';
import type { client_app, user_role } from '../generated/prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { SecurityLogService } from '../security-log/security-log.service';
import { toUserResponse, type UserResponse } from '../users/dto/user-response.dto';
import { hashPassword, verifyPassword } from './password';
import { SessionService } from './session.service';
import { normalizePhone } from './validation';

const MAX_FAILED_LOGINS = 5;
const LOCK_MS = 15 * 60 * 1000;
const APP_ROLE: Record<client_app, user_role> = { ADMIN_WEB: 'ADMIN', COURIER_APP: 'COURIER' };

const invalidCredentials = () =>
  new ApiError(401, 'INVALID_CREDENTIALS', 'Số điện thoại hoặc mật khẩu không đúng');

@Injectable()
export class AuthService {
  /** Băm giả để sai số điện thoại mất thời gian tương đương sai mật khẩu. */
  private readonly decoyHash = hashPassword(randomBytes(16).toString('hex'));

  constructor(
    private readonly prisma: PrismaService,
    private readonly sessions: SessionService,
    private readonly securityLog: SecurityLogService,
  ) {}

  async login(
    rawPhone: string,
    password: string,
    app: client_app,
  ): Promise<{ token: string; user: UserResponse }> {
    const user = await this.prisma.user.findUnique({ where: { phone: normalizePhone(rawPhone) } });

    if (!user?.passwordHash) {
      await verifyPassword(password, await this.decoyHash);
      await this.securityLog.record('LOGIN_FAILURE', null, user?.id ?? null);
      throw invalidCredentials();
    }

    if (user.lockedUntil && user.lockedUntil > new Date()) {
      await verifyPassword(password, await this.decoyHash);
      await this.securityLog.record('LOGIN_FAILURE', null, user.id);
      throw invalidCredentials();
    }

    if (!(await verifyPassword(password, user.passwordHash))) {
      await this.recordFailure(user.id);
      throw invalidCredentials();
    }

    if (!user.isActive) {
      await this.securityLog.record('LOGIN_FAILURE', null, user.id);
      throw invalidCredentials();
    }

    await this.prisma.user.update({
      where: { id: user.id },
      data: { failedLoginCount: 0, lockedUntil: null },
    });

    if (APP_ROLE[app] !== user.role) {
      await this.securityLog.record('LOGIN_FAILURE', null, user.id);
      throw new ApiError(403, 'WRONG_APP', 'Tài khoản này không dùng được ở ứng dụng này');
    }

    const token = await this.sessions.createSession(user.id, app);
    await this.securityLog.record('LOGIN_SUCCESS', user.id, user.id);
    return { token, user: toUserResponse(user) };
  }

  async logout(token: string): Promise<void> {
    await this.sessions.revokeSession(token);
  }

  private async recordFailure(userId: string): Promise<void> {
    // Tăng nguyên tử để nhiều yêu cầu cùng lúc không đếm thiếu.
    const { failedLoginCount } = await this.prisma.user.update({
      where: { id: userId },
      data: { failedLoginCount: { increment: 1 } },
      select: { failedLoginCount: true },
    });
    if (failedLoginCount >= MAX_FAILED_LOGINS) {
      await this.prisma.user.update({
        where: { id: userId },
        data: { failedLoginCount: 0, lockedUntil: new Date(Date.now() + LOCK_MS) },
      });
    }
    await this.securityLog.record('LOGIN_FAILURE', null, userId);
  }
}
