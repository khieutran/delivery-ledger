import { dueOf, toCompletion } from '../../completions/dto/completion.dto';
import type {
  CompletionPhoto,
  Order,
  OrderCompletion,
  OrderEvent,
  OrderItem,
  Run,
  OrderWage,
  RunPhoto,
} from '../../generated/prisma/client';
import { toCourierWage } from '../../earnings/dto/wage.dto';
import { orderCode } from '../../orders/dto/order-response.dto';
import { toRun } from '../../runs/dto/run.dto';
import { withItemDiff } from '../../orders/standard-snapshot';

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

/**
 * Đơn như nhân viên thấy: đủ để chuẩn bị, liên hệ và thu tiền. Giá đơn và còn phải thu có từ Phase 6
 * vì nhân viên thu tiền của khách; số tiền do máy chủ tính.
 */
export function toCourierOrder(
  order: Order & {
    items: OrderItem[];
    events: OrderEvent[];
    runs?: (Run & { photo: RunPhoto | null })[];
    completion?: (OrderCompletion & { photos: CompletionPhoto[] }) | null;
    wage?: OrderWage | null;
  },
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
    // Mở nhanh gói và mẫu từ chi tiết đơn (specs/013 US2, US4).
    packageId: order.packageId,
    templateId: order.templateId,
    // Nhãn thêm, bớt, đổi so với hàng chuẩn của gói (specs/013 FR-004).
    ...withItemDiff(
      order.standardItems,
      [...order.items]
        .sort((a, b) => a.position - b.position)
        .map((item) => ({ name: item.name, unit: item.unit, quantity: item.quantity, note: item.note })),
    ),
    priceVnd: order.priceVnd,
    depositVnd: order.depositVnd,
    dueVnd: order.completion ? order.completion.dueVnd : dueOf(order),
    gifts: order.gifts,
    note: order.note,
    failedContactCount: order.failedContactCount,
    contacts: order.events.map(toContact),
    run: order.runs?.[0] ? toRun(order.runs[0]) : null,
    completion: order.completion ? toCompletion(order.completion) : null,
    wage: order.wage ? toCourierWage(order.wage) : null,
  };
}
