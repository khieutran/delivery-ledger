import { PrismaPg } from '@prisma/adapter-pg';
import { hashPassword } from '../auth/password';
import { generateTemporaryPassword, normalizePhone } from '../auth/validation';
import { PrismaClient } from '../generated/prisma/client';

/** Đặt lại mật khẩu quản lý khi không còn ai đăng nhập được. Chạy được ở production. */
async function main(): Promise<void> {
  const rawPhone = process.argv[2];
  const databaseUrl = process.env.DATABASE_URL;
  if (!rawPhone) throw new Error('Usage: reset-admin-password <phone>');
  if (!databaseUrl) throw new Error('DATABASE_URL is required');

  const prisma = new PrismaClient({ adapter: new PrismaPg({ connectionString: databaseUrl }) });
  try {
    const user = await prisma.user.findFirst({ where: { phone: normalizePhone(rawPhone), role: 'ADMIN' } });
    if (!user) throw new Error('Admin account not found');

    const temporaryPassword = generateTemporaryPassword();
    await prisma.user.update({
      where: { id: user.id },
      data: {
        passwordHash: await hashPassword(temporaryPassword),
        mustChangePassword: true,
        failedLoginCount: 0,
        lockedUntil: null,
      },
    });
    await prisma.session.updateMany({
      where: { userId: user.id, revokedAt: null },
      data: { revokedAt: new Date() },
    });
    await prisma.securityEvent.create({ data: { type: 'PASSWORD_RESET', targetUserId: user.id } });
    console.log(`Temporary password: ${temporaryPassword}`);
  } finally {
    await prisma.$disconnect();
  }
}

void main().catch((error: unknown) => {
  console.error(error instanceof Error ? error.message : error);
  process.exitCode = 1;
});
