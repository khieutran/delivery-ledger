import { Injectable } from '@nestjs/common';
import { hashPassword } from '../auth/password';
import { SessionService } from '../auth/session.service';
import { generateTemporaryPassword } from '../auth/validation';
import { ApiError } from '../common/api-error';
import type { User } from '../generated/prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { SecurityLogService } from '../security-log/security-log.service';
import type { CreateStaffDto, UpdateStaffDto } from './dto/staff.dto';
import { toUserResponse, type UserResponse } from './dto/user-response.dto';

export interface TemporaryPasswordResponse {
  user: UserResponse;
  temporaryPassword: string;
}

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

const notFound = () => new ApiError(404, 'NOT_FOUND', 'Không tìm thấy nhân viên');

function rethrowPhoneTaken(error: unknown): never {
  if ((error as { code?: string }).code === 'P2002') {
    throw new ApiError(409, 'PHONE_TAKEN', 'Số điện thoại đã được dùng');
  }
  throw error;
}

/** Chỉ tác động tài khoản nhân viên giao. Tài khoản quản lý được coi như không tồn tại. */
@Injectable()
export class StaffService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly sessions: SessionService,
    private readonly securityLog: SecurityLogService,
  ) {}

  async list(): Promise<UserResponse[]> {
    const users = await this.prisma.user.findMany({
      where: { role: 'COURIER' },
      orderBy: { createdAt: 'asc' },
    });
    return users.map(toUserResponse);
  }

  async create(dto: CreateStaffDto): Promise<TemporaryPasswordResponse> {
    const temporaryPassword = generateTemporaryPassword();
    const user = await this.prisma.user
      .create({
        data: {
          ...dto,
          role: 'COURIER',
          passwordHash: await hashPassword(temporaryPassword),
          mustChangePassword: true,
        },
      })
      .catch(rethrowPhoneTaken);
    return { user: toUserResponse(user), temporaryPassword };
  }

  async update(id: string, dto: UpdateStaffDto): Promise<UserResponse> {
    await this.findCourier(id);
    const user = await this.prisma.user.update({ where: { id }, data: dto }).catch(rethrowPhoneTaken);
    return toUserResponse(user);
  }

  async lock(id: string, actorId: string): Promise<void> {
    await this.findCourier(id);
    await this.prisma.user.update({ where: { id }, data: { isActive: false } });
    await this.sessions.revokeUserSessions(id);
    await this.securityLog.record('ACCOUNT_LOCKED', actorId, id);
  }

  async unlock(id: string, actorId: string): Promise<void> {
    await this.findCourier(id);
    await this.prisma.user.update({
      where: { id },
      data: { isActive: true, failedLoginCount: 0, lockedUntil: null },
    });
    await this.securityLog.record('ACCOUNT_UNLOCKED', actorId, id);
  }

  async resetPassword(id: string, actorId: string): Promise<TemporaryPasswordResponse> {
    await this.findCourier(id);
    const temporaryPassword = generateTemporaryPassword();
    const user = await this.prisma.user.update({
      where: { id },
      data: {
        passwordHash: await hashPassword(temporaryPassword),
        mustChangePassword: true,
        failedLoginCount: 0,
        lockedUntil: null,
      },
    });
    await this.sessions.revokeUserSessions(id);
    await this.securityLog.record('PASSWORD_RESET', actorId, id);
    return { user: toUserResponse(user), temporaryPassword };
  }

  private async findCourier(id: string): Promise<User> {
    if (!UUID.test(id)) throw notFound();
    const user = await this.prisma.user.findFirst({ where: { id, role: 'COURIER' } });
    if (!user) throw notFound();
    return user;
  }
}
