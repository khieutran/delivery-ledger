import type { order_event_type, Prisma } from '../generated/prisma/client';

export interface OrderEventInput {
  orderId: string;
  type: order_event_type;
  actorId: string;
  fromAssigneeId?: string | null;
  toAssigneeId?: string | null;
  note?: string;
  phone?: string | null;
  clientId?: string | null;
  recordedAt?: Date;
}

/** Ghi lịch sử đơn trong cùng transaction với thay đổi. */
export async function recordEvents(tx: Prisma.TransactionClient, events: OrderEventInput[]): Promise<void> {
  if (events.length === 0) return;
  const now = new Date();
  await tx.orderEvent.createMany({
    data: events.map((event) => ({ ...event, recordedAt: event.recordedAt ?? now })),
  });
}
