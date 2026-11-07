import type { Order, OrderItem } from '../../generated/prisma/client';

/** Mã đơn hiển thị: DH và 6 chữ số. */
export function orderCode(number: number): string {
  return `DH${String(number).padStart(6, '0')}`;
}

/** Số trong mã đơn, hoặc null nếu chuỗi không phải mã đơn. */
export function numberFromCode(text: string): number | null {
  const match = /^DH(\d{1,9})$/i.exec(text.trim());
  return match ? Number(match[1]) : null;
}

export function toOrderSummary(order: Order) {
  return {
    id: order.id,
    code: orderCode(order.number),
    customerName: order.customerName,
    phones: order.phones,
    district: order.district,
    address: order.address,
    ceremonyDate: order.ceremonyDate.toISOString().slice(0, 10),
    ceremonyTime: order.ceremonyTime,
    packageId: order.packageId,
    packageName: order.packageName,
    priceVnd: order.priceVnd,
    templateId: order.templateId,
    templateName: order.templateName,
    depositVnd: order.depositVnd,
    gifts: order.gifts,
    note: order.note,
    staffLabel: order.staffLabel,
    source: order.source,
    status: order.status,
    createdAt: order.createdAt.toISOString(),
  };
}

export function toOrderDetail(order: Order & { items: OrderItem[] }) {
  return {
    ...toOrderSummary(order),
    items: order.items
      .sort((a, b) => a.position - b.position)
      .map((item) => ({
        name: item.name,
        unit: item.unit,
        quantity: item.quantity,
        note: item.note,
      })),
  };
}
