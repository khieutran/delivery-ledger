import { PrismaPg } from "@prisma/adapter-pg";
import { hashPassword } from "../auth/password";
import { PrismaClient, user_role } from "../generated/prisma/client";
import { addDays, daysOf, todayVn, weekStartOf } from "../schedules/week";

/** Mật khẩu của tài khoản giả, chỉ dùng cho dữ liệu mẫu. */
const SAMPLE_PASSWORD = "123456";

const SAMPLE_PACKAGES: Array<[string, number]> = [
  ["Gói 1", 999000],
  ["Gói 2", 1990000],
  ["Gói Mụ cao cấp", 2450000],
  ["Gói Đầy tháng cao cấp", 3290000],
  ["Gói Thần tài", 1490000],
  ["Gói Nhà mới", 2890000],
  ["Gói Xe", 790000],
];

type SampleItem = [name: string, unit: string, quantity: number];

const BABY: SampleItem[] = [
  ["Xôi gấc", "dĩa", 1],
  ["Chè đậu trắng", "chén", 12],
  ["Gà luộc", "con", 1],
  ["Trái cây", "mâm", 1],
  ["Hoa cúng", "bình", 2],
  ["Nhang đèn", "bộ", 1],
];

const BASIC: SampleItem[] = [
  ["Trái cây", "mâm", 1],
  ["Hoa cúng", "bình", 1],
  ["Nhang đèn", "bộ", 1],
];

/** Hàng chuẩn giả của từng gói (specs/013 R1): hàng hóa của đơn điền sẵn từ đây. */
const SAMPLE_PACKAGE_ITEMS: Record<string, SampleItem[]> = {
  "Gói 1": BASIC,
  "Gói 2": [...BASIC, ["Xôi", "dĩa", 1], ["Gà luộc", "con", 1]],
  "Gói Mụ cao cấp": [...BABY, ["Hài giấy", "đôi", 12]],
  "Gói Đầy tháng cao cấp": BABY,
  "Gói Thần tài": [
    ["Heo quay", "miếng", 1],
    ["Trái cây", "mâm", 1],
    ["Hoa cúng", "bình", 2],
    ["Nhang đèn", "bộ", 1],
  ],
  "Gói Nhà mới": [
    ["Gà luộc", "con", 1],
    ["Xôi", "dĩa", 1],
    ["Trái cây", "mâm", 1],
    ["Hoa cúng", "bình", 2],
    ["Nhang đèn", "bộ", 1],
  ],
  "Gói Xe": BASIC,
};

const SAMPLE_TEMPLATES = [
  "Đầy tháng bé gái",
  "Đầy tháng bé trai",
  "Thôi nôi bé gái",
  "Thôi nôi bé trai",
  "Cúng mụ bé gái",
  "Cúng mụ bé trai",
  "Thần tài thổ địa",
  "Nhà mới",
  "Cúng xe mới",
];

/** Chỉ tạo khi chưa có, không ghi đè giá hoặc hàng chuẩn quản lý đã sửa. */
async function seedCatalog(prisma: PrismaClient): Promise<void> {
  for (const [index, [name, priceVnd]] of SAMPLE_PACKAGES.entries()) {
    const pkg = await prisma.package.upsert({
      where: { name },
      create: { name, priceVnd, sortOrder: index + 1 },
      update: {},
      include: { _count: { select: { items: true } } },
    });
    if (pkg._count.items > 0) continue;
    await prisma.packageItem.createMany({
      data: (SAMPLE_PACKAGE_ITEMS[name] ?? BASIC).map(
        ([itemName, unit, quantity], position) => ({
          packageId: pkg.id,
          name: itemName,
          unit,
          quantity,
          position,
        }),
      ),
    });
  }
  for (const name of SAMPLE_TEMPLATES) {
    await prisma.ceremonyTemplate.upsert({
      where: { name },
      create: { name },
      update: {},
    });
  }
}

/** Tài khoản nhận chuyển khoản giả để thử VietQR ngay (specs/011); không ghi đè tài khoản quản lý đã cài. */
async function seedPaymentAccount(prisma: PrismaClient): Promise<void> {
  await prisma.companySettings.updateMany({
    where: { id: 1, bankAccount: "" },
    data: {
      bankBin: "970436",
      bankAccount: "0123456789",
      bankAccountName: "CONG TY MAU",
    },
  });
}

/** Thông tin công ty giả để nhân viên xem ngay ở tab Khác > Công ty (specs/013 US5); không ghi đè. */
async function seedCompany(prisma: PrismaClient): Promise<void> {
  await prisma.companySettings.updateMany({
    where: { id: 1, name: "" },
    data: { name: "Công ty Mẫu" },
  });
  await prisma.companySettings.updateMany({
    where: { id: 1, address: "" },
    data: { address: "1 Đường Mẫu, Quận 1" },
  });
  await prisma.companySettings.updateMany({
    where: { id: 1, phone: "" },
    data: { phone: "0900000100" },
  });
}

/**
 * Lịch giả tuần này cho nhân viên mẫu (specs/014): thứ Hai tới thứ Bảy đủ hai ca, Chủ nhật nghỉ, một ghi chú.
 * Tuần sau để trống để thấy cảnh "chưa đăng ký". Đã có lịch tuần này thì không ghi đè.
 */
async function seedSchedule(
  prisma: PrismaClient,
  courierId: string,
): Promise<void> {
  const weekStart = weekStartOf(todayVn(new Date()));
  const asDate = (day: string) => new Date(`${day}T00:00:00.000Z`);
  if (
    await prisma.workWeek.findUnique({
      where: {
        userId_weekStart: { userId: courierId, weekStart: asDate(weekStart) },
      },
    })
  ) {
    return;
  }
  const sunday = addDays(weekStart, 6);
  await prisma.$transaction([
    prisma.workWeek.create({
      data: {
        userId: courierId,
        weekStart: asDate(weekStart),
        submittedAt: new Date(),
        submittedById: courierId,
      },
    }),
    prisma.workDay.createMany({
      data: daysOf(weekStart)
        .filter((day) => day !== sunday)
        .map((day, index) => ({
          userId: courierId,
          day: asDate(day),
          morning: true,
          afternoon: true,
          note: index === 2 ? "Chiều về trước 17:00" : "",
          updatedById: courierId,
        })),
      skipDuplicates: true,
    }),
  ]);
}

async function main(): Promise<void> {
  if (process.env.APP_ENV === "production") {
    throw new Error("Seed is disabled in production");
  }
  const databaseUrl = process.env.DATABASE_URL;
  if (!databaseUrl) throw new Error("DATABASE_URL is required for seed");

  const prisma = new PrismaClient({
    adapter: new PrismaPg({ connectionString: databaseUrl }),
  });
  try {
    let courierId = "";
    for (const user of [
      { fullName: "Quản Lý Mẫu", phone: "0900000001", role: user_role.ADMIN },
      {
        fullName: "Nhân Viên Mẫu",
        phone: "0900000002",
        role: user_role.COURIER,
      },
    ]) {
      const saved = await prisma.user.upsert({
        where: { phone: user.phone },
        create: user,
        update: user,
      });
      if (user.role === user_role.COURIER) courierId = saved.id;
      // Chạy lại seed không ghi đè mật khẩu đã đổi.
      if (!saved.passwordHash) {
        await prisma.user.update({
          where: { id: saved.id },
          data: { passwordHash: await hashPassword(SAMPLE_PASSWORD) },
        });
      }
    }
    await seedCatalog(prisma);
    await seedPaymentAccount(prisma);
    await seedCompany(prisma);
    await seedSchedule(prisma, courierId);
  } finally {
    await prisma.$disconnect();
  }
}

void main().catch((error: unknown) => {
  console.error(error);
  process.exitCode = 1;
});
