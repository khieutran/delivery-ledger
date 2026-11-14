import { ApiError } from '../common/api-error';
import type { Prisma } from '../generated/prisma/client';
import type { OrderInput } from './dto/order-input.dto';
import { snapshotColumn, takeSnapshot } from './standard-snapshot';

type Tx = Prisma.TransactionClient;

/** Dùng lại khách có cùng số chính, chưa có thì tạo mới. */
async function customerFor(tx: Tx, input: OrderInput): Promise<string> {
  const existing = await tx.customer.findFirst({
    where: { phones: { has: input.phones[0] } },
    select: { id: true },
  });
  if (existing) return existing.id;
  const created = await tx.customer.create({
    data: { name: input.customerName, phones: input.phones },
  });
  return created.id;
}

/** Gói và mẫu được chọn phải có thật. */
export async function ensureCatalogRefs(tx: Tx, inputs: OrderInput[]): Promise<void> {
  const packageIds = [...new Set(inputs.map((input) => input.packageId).filter((id): id is string => id !== null))];
  const templateIds = [...new Set(inputs.map((input) => input.templateId).filter((id): id is string => id !== null))];
  if (packageIds.length && (await tx.package.count({ where: { id: { in: packageIds } } })) !== packageIds.length) {
    throw new ApiError(400, 'VALIDATION_ERROR', 'Gói không tồn tại');
  }
  if (
    templateIds.length &&
    (await tx.ceremonyTemplate.count({
      where: { id: { in: templateIds } },
    })) !== templateIds.length
  ) {
    throw new ApiError(400, 'VALIDATION_ERROR', 'Mẫu không tồn tại');
  }
}

export function orderData(input: OrderInput) {
  return {
    customerName: input.customerName,
    phones: input.phones,
    district: input.district,
    address: input.address,
    ceremonyDate: new Date(`${input.ceremonyDate}T00:00:00.000Z`),
    ceremonyTime: input.ceremonyTime,
    packageId: input.packageId,
    packageName: input.packageName,
    priceVnd: input.priceVnd,
    templateId: input.templateId,
    templateName: input.templateName,
    depositVnd: input.depositVnd,
    gifts: input.gifts,
    note: input.note,
    staffLabel: input.staffLabel,
    source: input.source,
  };
}

export function itemRows(input: OrderInput) {
  return input.items.map((item, position) => ({ ...item, position }));
}

/** Tạo một đơn kèm hàng hóa trong giao dịch có sẵn. */
export async function createOrder(tx: Tx, input: OrderInput, createdById: string, importId?: string) {
  return tx.order.create({
    data: {
      ...orderData(input),
      customerId: await customerFor(tx, input),
      createdById,
      importId,
      items: { create: itemRows(input) },
      standardItems: snapshotColumn(await takeSnapshot(tx, input.packageId)),
    },
    include: { items: true },
  });
}
