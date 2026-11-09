import type { Order, OrderEvent, OrderItem } from '../../generated/prisma/client';

type Person = { id: string; fullName: string };
type WithAssignee = Order & { assignee?: Person | null; returnedBy?: Person | null };
type EventWithPeople = OrderEvent & { actor: Person; fromAssignee: Person | null; toAssignee: Person | null };

/** Chỉ lấy id và tên người dùng khi đọc kèm đơn. */
export const PERSON = { select: { id: true, fullName: true } } as const;

/** Mã đơn hiển thị: DH và 6 chữ số. */
export function orderCode(number: number): string {
  return `DH${String(number).padStart(6, '0')}`;
}

/** Số trong mã đơn, hoặc null nếu chuỗi không phải mã đơn. */
export function numberFromCode(text: string): number | null {
  const match = /^DH(\d{1,9})$/i.exec(text.trim());
  return match ? Number(match[1]) : null;
}

function person(value: Person | null) {
  return value ? { id: value.id, fullName: value.fullName } : null;
}

export function toOrderSummary(order: WithAssignee) {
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
    assignee: order.assignee ? { id: order.assignee.id, fullName: order.assignee.fullName } : null,
    failedContactCount: order.failedContactCount,
    returned:
      order.returnedBy && order.returnedAt
        ? { by: person(order.returnedBy)!, at: order.returnedAt.toISOString(), reason: order.returnReason ?? '' }
        : null,
    createdAt: order.createdAt.toISOString(),
  };
}

export function toOrderEvent(event: EventWithPeople) {
  return {
    id: event.id,
    type: event.type,
    actor: person(event.actor)!,
    from: person(event.fromAssignee),
    to: person(event.toAssignee),
    note: event.note,
    phone: event.phone,
    recordedAt: event.recordedAt.toISOString(),
  };
}

export function toOrderDetail(order: WithAssignee & { items: OrderItem[]; events?: EventWithPeople[] }) {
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
    events: (order.events ?? []).map(toOrderEvent),
  };
}
