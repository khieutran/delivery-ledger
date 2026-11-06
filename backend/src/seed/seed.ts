import { PrismaPg } from '@prisma/adapter-pg';
import { PrismaClient, user_role } from '../generated/prisma/client';

async function main(): Promise<void> {
  if (process.env.APP_ENV === 'production') {
    throw new Error('Seed is disabled in production');
  }
  const databaseUrl = process.env.DATABASE_URL;
  if (!databaseUrl) throw new Error('DATABASE_URL is required for seed');

  const prisma = new PrismaClient({ adapter: new PrismaPg({ connectionString: databaseUrl }) });
  try {
    for (const user of [
      { fullName: 'Quản Lý Mẫu', phone: '0900000001', role: user_role.ADMIN },
      { fullName: 'Nhân Viên Mẫu', phone: '0900000002', role: user_role.COURIER },
    ]) {
      await prisma.user.upsert({ where: { phone: user.phone }, create: user, update: user });
    }
  } finally {
    await prisma.$disconnect();
  }
}

void main().catch((error: unknown) => {
  console.error(error);
  process.exitCode = 1;
});
