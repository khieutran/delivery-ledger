import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import type { DuplicateCheck, ImportInput } from './dto/order-input.dto';
import type { Prisma } from '../generated/prisma/client';
import type { OrderInput } from './dto/order-input.dto';
import { ensureCatalogRefs, itemRows, orderData } from './order-writer';
import { snapshotColumn, takeSnapshot } from './standard-snapshot';

/** Khách theo số chính: dùng lại khách đã có, tạo một lần cho các khách mới. */
async function customerIds(tx: Prisma.TransactionClient, rows: OrderInput[]): Promise<Map<string, string>> {
  const primaries = [...new Set(rows.map((row) => row.phones[0]))];
  const existing = await tx.customer.findMany({
    where: { phones: { hasSome: primaries } },
    select: { id: true, phones: true },
  });
  const ids = new Map<string, string>();
  for (const customer of existing) {
    for (const phone of customer.phones) if (primaries.includes(phone) && !ids.has(phone)) ids.set(phone, customer.id);
  }
  const missing = rows.filter(
    (row, index) => !ids.has(row.phones[0]) && rows.findIndex((other) => other.phones[0] === row.phones[0]) === index,
  );
  if (missing.length) {
    const created = await tx.customer.createManyAndReturn({
      data: missing.map((row) => ({
        name: row.customerName,
        phones: row.phones,
      })),
      select: { id: true, phones: true },
    });
    for (const customer of created) ids.set(customer.phones[0], customer.id);
  }
  return ids;
}

@Injectable()
export class OrderImportService {
  constructor(private readonly prisma: PrismaService) {}

  /** Chỉ số các dòng trùng đơn còn mở: cùng số chính và cùng ngày cúng. */
  async check(input: DuplicateCheck) {
    const phones = [...new Set(input.rows.map((row) => row.phone))];
    const dates = [...new Set(input.rows.map((row) => row.ceremonyDate))];
    if (!phones.length) return { duplicates: [] };
    const existing = await this.prisma.order.findMany({
      where: {
        status: { not: 'CANCELLED' },
        ceremonyDate: {
          in: dates.map((date) => new Date(`${date}T00:00:00.000Z`)),
        },
        phones: { hasSome: phones },
      },
      select: { phones: true, ceremonyDate: true },
    });
    const taken = new Set(
      existing.map((order) => `${order.phones[0]}|${order.ceremonyDate.toISOString().slice(0, 10)}`),
    );
    const duplicates = input.rows.flatMap((row, index) =>
      taken.has(`${row.phone}|${row.ceremonyDate}`) ? [index] : [],
    );
    return { duplicates };
  }

  /** Lưu mọi dòng trong một giao dịch. Một dòng lỗi thì không lưu dòng nào. */
  async save(input: ImportInput, createdById: string) {
    return this.prisma.$transaction(
      async (tx) => {
        await ensureCatalogRefs(tx, input.rows);
        const record = await tx.orderImport.create({
          data: {
            fileName: input.fileName,
            createdById,
            rowCount: input.rowCount,
            savedCount: input.rows.length,
            skippedCount: input.rowCount - input.rows.length,
          },
        });
        const customers = await customerIds(tx, input.rows);
        // Chụp hàng chuẩn mỗi gói một lần cho cả file (specs/013 FR-003).
        const snapshots = new Map<string | null, Awaited<ReturnType<typeof takeSnapshot>>>();
        for (const row of input.rows) {
          if (!snapshots.has(row.packageId)) snapshots.set(row.packageId, await takeSnapshot(tx, row.packageId));
        }
        const orders = await tx.order.createManyAndReturn({
          data: input.rows.map((row) => ({
            ...orderData(row),
            customerId: customers.get(row.phones[0])!,
            createdById,
            importId: record.id,
            standardItems: snapshotColumn(snapshots.get(row.packageId) ?? null),
          })),
          select: { id: true, number: true },
        });
        orders.sort((a, b) => a.number - b.number);
        await tx.orderItem.createMany({
          data: input.rows.flatMap((row, index) =>
            itemRows(row).map((item) => ({
              ...item,
              orderId: orders[index].id,
            })),
          ),
        });
        return { importId: record.id, saved: input.rows.length };
      },
      { timeout: 60_000 },
    );
  }
}
