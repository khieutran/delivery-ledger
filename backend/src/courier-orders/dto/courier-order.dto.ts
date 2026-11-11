import type { Order, OrderEvent, OrderItem, Run, RunPhoto } from '../../generated/prisma/client';
import { orderCode } from '../../orders/dto/order-response.dto';
import { toRun } from '../../runs/dto/run.dto';

export { LIVE_RUN } from '../../runs/dto/run.dto';

export function toContact(event: OrderEvent) {
  return {
    id: event.id,
    result: event.type === 'CONTACT_SUCCEEDED' ? 'REACHED' : 'NOT_REACHED',
    phone: event.phone ?? '',
    note: event.note,
    recordedAt: event.recordedAt.toISOString(),
  };
}

/** Đơn như nhân viên thấy: đủ để chuẩn bị và liên hệ, không có giá bán (số liệu của quản lý). */
export function toCourierOrder(
  order: Order & { items: OrderItem[]; events: OrderEvent[]; runs?: (Run & { photo: RunPhoto | null })[] },
) {
  return {
    id: order.id,
    code: orderCode(order.number),
    status: order.status,
    customerName: order.customerName,
    phones: order.phones,
    district: order.district,
    address: order.address,
    ceremonyDate: order.ceremonyDate.toISOString().slice(0, 10),
    ceremonyTime: order.ceremonyTime,
    packageName: order.packageName,
    templateName: order.templateName,
    items: [...order.items]
      .sort((a, b) => a.position - b.position)
      .map((item) => ({ name: item.name, unit: item.unit, quantity: item.quantity, note: item.note })),
    depositVnd: order.depositVnd,
    gifts: order.gifts,
    note: order.note,
    failedContactCount: order.failedContactCount,
    contacts: order.events.map(toContact),
    run: order.runs?.[0] ? toRun(order.runs[0]) : null,
  };
}
