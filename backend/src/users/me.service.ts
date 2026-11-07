import { Injectable } from '@nestjs/common';
import { hashPassword, verifyPassword } from '../auth/password';
import { SessionService } from '../auth/session.service';
import { validatePassword } from '../auth/validation';
import { ApiError } from '../common/api-error';
import type { User } from '../generated/prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { SecurityLogService } from '../security-log/security-log.service';
import type { ChangePasswordDto } from './dto/change-password.dto';

@Injectable()
export class MeService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly sessions: SessionService,
    private readonly securityLog: SecurityLogService,
  ) {}

  /** Giữ phiên đang dùng, thu hồi các phiên khác của người dùng. */
  async changePassword(user: User, sessionToken: string, dto: ChangePasswordDto): Promise<void> {
    const matches = user.passwordHash && (await verifyPassword(dto.currentPassword, user.passwordHash));
    if (!matches) {
      throw new ApiError(400, 'WRONG_CURRENT_PASSWORD', 'Mật khẩu hiện tại không đúng');
    }

    const problem = validatePassword(dto.newPassword, dto.currentPassword, user.phone);
    if (problem) throw new ApiError(400, 'WEAK_PASSWORD', problem);

    await this.prisma.user.update({
      where: { id: user.id },
      data: { passwordHash: await hashPassword(dto.newPassword), mustChangePassword: false },
    });
    await this.sessions.revokeUserSessions(user.id, sessionToken);
    await this.securityLog.record('PASSWORD_CHANGED', user.id, user.id);
  }
}
