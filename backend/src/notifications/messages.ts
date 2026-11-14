import type { notification_kind } from '../generated/prisma/client';

/** Nội dung một thông báo đẩy: chữ hiện trên điện thoại và dữ liệu để app mở đúng màn. */
export interface PushMessage {
  kind: notification_kind;
  title: string;
  body: string;
  data: Record<string, string>;
}

interface OrderRef {
  id: string;
  code: string;
  customerName: string;
  /** YYYY-MM-DD */
  ceremonyDate: string;
}

const MAX_DISTRICTS = 3;

/** YYYY-MM-DD thành dd/mm. */
function dayMonth(date: string): string {
  const [, month, day] = date.split('-');
  return `${day}/${month}`;
}

/** Một thông báo gộp cho mọi đơn của một lần chia. */
export function ordersAssigned(orders: { ceremonyDate: string; district: string }[]): PushMessage {
  const sorted = [...orders].sort((a, b) => a.ceremonyDate.localeCompare(b.ceremonyDate));
  const earliest = sorted[0].ceremonyDate;
  const districts = [...new Set(sorted.map((order) => order.district))];
  const shown = districts.slice(0, MAX_DISTRICTS).join(', ');
  return {
    kind: 'ORDERS_ASSIGNED',
    title: `Có ${orders.length} đơn mới`,
    body: `Ngày ${dayMonth(earliest)}: ${shown}${districts.length > MAX_DISTRICTS ? '…' : ''}`,
    data: { route: `orders?date=${earliest}`, date: earliest },
  };
}

export function orderUnassigned(order: OrderRef): PushMessage {
  return {
    kind: 'ORDER_UNASSIGNED',
    title: `Đơn ${order.code} đã được chuyển`,
    body: `${order.customerName} · ${dayMonth(order.ceremonyDate)}`,
    data: { route: 'orders', orderId: order.id },
  };
}

export function orderCancelled(order: OrderRef): PushMessage {
  return {
    kind: 'ORDER_CANCELLED',
    title: `Đơn ${order.code} đã hủy`,
    body: `${order.customerName} · ${dayMonth(order.ceremonyDate)}`,
    data: { route: 'orders', orderId: order.id },
  };
}

export function orderChanged(order: OrderRef): PushMessage {
  return {
    kind: 'ORDER_CHANGED',
    title: `Đơn ${order.code} đổi thông tin`,
    body: 'Ngày giờ hoặc địa chỉ mới, mở để xem',
    data: { route: `order/${order.id}`, orderId: order.id },
  };
}

/** Thông báo công ty mới: tiêu đề cố định, nội dung là tiêu đề thông báo (specs/013 FR-014). */
export function announcementPosted(announcement: { id: string; title: string }): PushMessage {
  return {
    kind: 'ANNOUNCEMENT',
    title: 'Thông báo mới',
    body: announcement.title,
    data: { route: `announcement/${announcement.id}`, announcementId: announcement.id },
  };
}
