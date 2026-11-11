import { Prisma } from '../generated/prisma/client';

/** Đơn đã chia mà chưa tới nơi thì mới xét trễ. */
const WATCHED: readonly string[] = ['ASSIGNED', 'CONTACTED', 'ON_THE_WAY'];
const TIME = /^(\d{1,2}):(\d{2})$/;

export type LateState = 'SOON' | 'LATE' | null;

/** Giờ hẹn (giờ Việt Nam) của đơn đổi ra thời điểm; không có giờ hẹn thì null. */
export function appointmentOf(ceremonyDate: Date, ceremonyTime: string | null): Date | null {
  const match = ceremonyTime ? TIME.exec(ceremonyTime) : null;
  if (!match) return null;
  return new Date(
    Date.UTC(
      ceremonyDate.getUTCFullYear(),
      ceremonyDate.getUTCMonth(),
      ceremonyDate.getUTCDate(),
      Number(match[1]) - 7,
      Number(match[2]),
    ),
  );
}

/** Trạng thái trễ khi đọc (data-model: Trạng thái trễ). */
export function lateOf(
  order: { status: string; ceremonyDate: Date; ceremonyTime: string | null },
  arrivedAt: Date | null | undefined,
  lateMinutes: number,
  now: Date,
): { late: LateState; arrivedLateMinutes: number | null } {
  const appointment = appointmentOf(order.ceremonyDate, order.ceremonyTime);
  if (!appointment) return { late: null, arrivedLateMinutes: null };
  if ((order.status === 'ARRIVED' || order.status === 'COMPLETED') && arrivedAt) {
    const minutes = Math.floor((arrivedAt.getTime() - appointment.getTime()) / 60_000);
    return { late: null, arrivedLateMinutes: minutes > 0 ? minutes : null };
  }
  if (!WATCHED.includes(order.status)) return { late: null, arrivedLateMinutes: null };
  if (now >= appointment) return { late: 'LATE', arrivedLateMinutes: null };
  if (now.getTime() >= appointment.getTime() - lateMinutes * 60_000) return { late: 'SOON', arrivedLateMinutes: null };
  return { late: null, arrivedLateMinutes: null };
}

/** Điều kiện SQL của bộ lọc Trễ: đơn chưa tới, đã qua mốc cảnh báo. Cùng quy tắc với `lateOf`. */
export function lateSql(lateMinutes: number): Prisma.Sql {
  return Prisma.sql`status IN ('ASSIGNED', 'CONTACTED', 'ON_THE_WAY')
    AND ceremony_time ~ '^[0-9]{1,2}:[0-9]{2}$'
    AND ((ceremony_date + ceremony_time::time) AT TIME ZONE 'Asia/Ho_Chi_Minh') - make_interval(mins => ${lateMinutes}) <= now()`;
}
