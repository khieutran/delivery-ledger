import { Injectable } from '@nestjs/common';
import { ApiError } from '../common/api-error';
import { Prisma } from '../generated/prisma/client';
import { scheduleChanged } from '../notifications/messages';
import { NotificationsService } from '../notifications/notifications.service';
import { orderCode } from '../orders/dto/order-response.dto';
import { PrismaService } from '../prisma/prisma.service';
import { type CourierWeekInput, type DayInput, weekOutOfRange } from './dto/schedule.dto';
import { ScheduleClock } from './schedule-clock';
import { addDays, covers, daysOf, isLocked, lockedAt, type Shift, shiftOf, weekStartOf, weeksForCourier } from './week';

type Tx = Prisma.TransactionClient;

/** Đơn nhân viên đang giữ (research R6). */
export const HELD_STATUSES = ['ASSIGNED', 'CONTACTED', 'ON_THE_WAY', 'ARRIVED'] as const;

interface DayValue {
  morning: boolean;
  afternoon: boolean;
  note: string;
}

interface HeldOrder {
  id: string;
  code: string;
  date: string;
  shift: Shift;
}

const SHIFT_NAMES: Record<Shift, string> = { MORNING: 'ca sáng', AFTERNOON: 'ca chiều', DAY: 'cả ngày' };

const EMPTY: DayValue = { morning: false, afternoon: false, note: '' };

const dateOf = (value: Date) => value.toISOString().slice(0, 10);
const asDate = (day: string) => new Date(`${day}T00:00:00.000Z`);
const sameValue = (a: DayValue, b: DayValue) =>
  a.morning === b.morning && a.afternoon === b.afternoon && a.note === b.note;

/** Lịch làm việc theo tuần (specs/014). */
@Injectable()
export class SchedulesService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly clock: ScheduleClock,
    private readonly notifications: NotificationsService,
  ) {}

  // ---------- đọc ----------

  /** Ngày đăng ký của một nhân viên trong tuần, theo ngày. */
  private async dayValues(db: Tx | PrismaService, userId: string, weekStart: string): Promise<Map<string, DayValue>> {
    const rows = await db.workDay.findMany({
      where: {
        userId,
        day: { gte: asDate(weekStart), lte: asDate(addDays(weekStart, 6)) },
      },
    });
    return new Map(
      rows.map((row) => [dateOf(row.day), { morning: row.morning, afternoon: row.afternoon, note: row.note }]),
    );
  }

  /** Thời điểm thay đổi gần nhất của tuần (research R13); null khi chưa có gì. */
  private async version(db: Tx | PrismaService, userId: string, weekStart: string): Promise<string | null> {
    const week = await db.workWeek.findUnique({
      where: { userId_weekStart: { userId, weekStart: asDate(weekStart) } },
    });
    const latestDay = await db.workDay.aggregate({
      where: {
        userId,
        day: { gte: asDate(weekStart), lte: asDate(addDays(weekStart, 6)) },
      },
      _max: { updatedAt: true },
    });
    const times = [week?.submittedAt, latestDay._max.updatedAt].filter((time): time is Date => !!time);
    if (!times.length) return null;
    return new Date(Math.max(...times.map((time) => time.getTime()))).toISOString();
  }

  /** Đơn đang giữ của nhân viên trong các ngày đã cho, kèm ca. */
  async heldOrders(db: Tx | PrismaService, userId: string, from: string, to: string): Promise<HeldOrder[]> {
    const orders = await db.order.findMany({
      where: {
        assigneeId: userId,
        status: { in: [...HELD_STATUSES] },
        ceremonyDate: { gte: asDate(from), lte: asDate(to) },
      },
      select: {
        id: true,
        number: true,
        ceremonyDate: true,
        ceremonyTime: true,
      },
      orderBy: [{ ceremonyDate: 'asc' }, { number: 'asc' }],
    });
    return orders.map((order) => ({
      id: order.id,
      code: orderCode(order.number),
      date: dateOf(order.ceremonyDate),
      shift: shiftOf(order.ceremonyTime),
    }));
  }

  private ordersOfDay(held: HeldOrder[], date: string) {
    const of = (shift: 'MORNING' | 'AFTERNOON') =>
      held
        .filter((order) => order.date === date && (order.shift === shift || order.shift === 'DAY'))
        .map((order) => order.code);
    return { morning: of('MORNING'), afternoon: of('AFTERNOON') };
  }

  /** Tuần của nhân viên theo `contracts/api.md` (`GET /me/schedule`). */
  async courierWeek(userId: string, week: string | undefined) {
    const now = this.clock.now();
    const allowed = weeksForCourier(now);
    const weekStart = week ?? allowed[1];
    if (!allowed.includes(weekStart)) throw weekOutOfRange();
    return this.weekResponse(this.prisma, userId, weekStart, now);
  }

  private async weekResponse(db: Tx | PrismaService, userId: string, weekStart: string, now: Date) {
    const [values, week, held, version] = await Promise.all([
      this.dayValues(db, userId, weekStart),
      db.workWeek.findUnique({
        where: { userId_weekStart: { userId, weekStart: asDate(weekStart) } },
      }),
      this.heldOrders(db, userId, weekStart, addDays(weekStart, 6)),
      this.version(db, userId, weekStart),
    ]);
    return {
      weekStart,
      submittedAt: week?.submittedAt.toISOString() ?? null,
      version,
      serverTime: now.toISOString(),
      days: daysOf(weekStart).map((date) => {
        const value = values.get(date) ?? EMPTY;
        return {
          date,
          ...value,
          lockedAt: lockedAt(date).toISOString(),
          locked: isLocked(date, now),
          orders: this.ordersOfDay(held, date),
        };
      }),
    };
  }

  /** Lịch tuần của mọi nhân viên đang hoạt động cho quản lý (`GET /schedules`). */
  async managerWeek(weekStart: string, db: Tx | PrismaService = this.prisma) {
    const couriers = await db.user.findMany({
      where: { role: 'COURIER', isActive: true },
      select: { id: true, fullName: true, phone: true },
      orderBy: [{ fullName: 'asc' }, { phone: 'asc' }],
    });
    const ids = couriers.map((courier) => courier.id);
    const end = addDays(weekStart, 6);
    const [weeks, days, held] = await Promise.all([
      db.workWeek.findMany({
        where: { userId: { in: ids }, weekStart: asDate(weekStart) },
      }),
      db.workDay.findMany({
        where: {
          userId: { in: ids },
          day: { gte: asDate(weekStart), lte: asDate(end) },
        },
      }),
      db.order.findMany({
        where: {
          assigneeId: { in: ids },
          status: { in: [...HELD_STATUSES] },
          ceremonyDate: { gte: asDate(weekStart), lte: asDate(end) },
        },
        select: {
          assigneeId: true,
          number: true,
          ceremonyDate: true,
          ceremonyTime: true,
        },
        orderBy: [{ ceremonyDate: 'asc' }, { number: 'asc' }],
      }),
    ]);
    const submitted = new Map(weeks.map((week) => [week.userId, week.submittedAt]));
    const value = new Map(days.map((day) => [`${day.userId}|${dateOf(day.day)}`, day]));
    const dates = daysOf(weekStart);
    const rows = couriers.map((courier) => {
      const mine: HeldOrder[] = held
        .filter((order) => order.assigneeId === courier.id)
        .map((order) => ({
          id: '',
          code: orderCode(order.number),
          date: dateOf(order.ceremonyDate),
          shift: shiftOf(order.ceremonyTime),
        }));
      return {
        ...courier,
        submittedAt: submitted.get(courier.id)?.toISOString() ?? null,
        days: dates.map((date) => {
          const day = value.get(`${courier.id}|${date}`);
          return {
            date,
            morning: day?.morning ?? false,
            afternoon: day?.afternoon ?? false,
            note: day?.note ?? '',
            orders: this.ordersOfDay(mine, date),
          };
        }),
      };
    });
    return {
      weekStart,
      couriers: rows,
      totals: dates.map((date, index) => ({
        date,
        morning: rows.filter((row) => row.days[index].morning).length,
        afternoon: rows.filter((row) => row.days[index].afternoon).length,
      })),
    };
  }

  // ---------- ghi ----------

  /** Ca bị tắt mà đang có đơn (research R6). */
  private droppedWithOrders(date: string, before: DayValue, after: DayValue, held: HeldOrder[]) {
    const ofDay = held.filter((order) => order.date === date);
    const blocked: { date: string; shift: Shift; orders: string[] }[] = [];
    for (const shift of ['MORNING', 'AFTERNOON', 'DAY'] as const) {
      const orders = ofDay.filter((order) => order.shift === shift).map((order) => order.code);
      if (orders.length && covers(before, shift) && !covers(after, shift)) blocked.push({ date, shift, orders });
    }
    return blocked;
  }

  /** Ghi một ngày đã đổi kèm lịch sử. Ngày không ca, không ghi chú thì xóa dòng. */
  private async writeDay(
    tx: Tx,
    userId: string,
    date: string,
    before: DayValue | undefined,
    after: DayValue,
    actorId: string,
  ) {
    const key = { userId_day: { userId, day: asDate(date) } };
    if (!after.morning && !after.afternoon && !after.note) {
      if (before) await tx.workDay.delete({ where: key });
    } else {
      await tx.workDay.upsert({
        where: key,
        create: {
          userId,
          day: asDate(date),
          ...after,
          updatedById: actorId,
          updatedAt: new Date(),
        },
        update: { ...after, updatedById: actorId, updatedAt: new Date() },
      });
    }
    await tx.workDayChange.create({
      data: {
        userId,
        day: asDate(date),
        actorId,
        before: before ? { ...before } : Prisma.DbNull,
        after: { ...after },
      },
    });
  }

  private async markSubmitted(tx: Tx, userId: string, weekStart: string, actorId: string) {
    await tx.workWeek.upsert({
      where: { userId_weekStart: { userId, weekStart: asDate(weekStart) } },
      create: {
        userId,
        weekStart: asDate(weekStart),
        submittedAt: new Date(),
        submittedById: actorId,
      },
      update: { submittedAt: new Date(), submittedById: actorId },
    });
  }

  /** Nhân viên gửi lịch tuần (`PUT /me/schedule`): chỉ ghi ngày đổi, kiểm phiên bản, khóa, ca có đơn. */
  async saveCourierWeek(userId: string, input: CourierWeekInput) {
    const now = this.clock.now();
    if (!weeksForCourier(now).includes(input.weekStart)) throw weekOutOfRange();
    return this.prisma.$transaction(async (tx) => {
      // Khóa dòng nhân viên để hai lần gửi cùng lúc không chen nhau.
      await tx.$queryRaw`SELECT id FROM users WHERE id = ${userId}::uuid FOR UPDATE`;
      if ((await this.version(tx, userId, input.weekStart)) !== input.baseVersion) {
        throw new ApiError(409, 'SCHEDULE_STALE', 'Quản lý vừa sửa lịch, xem lại rồi gửi');
      }
      const values = await this.dayValues(tx, userId, input.weekStart);
      const held = await this.heldOrders(tx, userId, input.weekStart, addDays(input.weekStart, 6));
      const changed = input.days.filter((day) => !sameValue(values.get(day.date) ?? EMPTY, day));
      const locked = changed.filter((day) => isLocked(day.date, now)).map((day) => day.date);
      if (locked.length) {
        throw new ApiError(409, 'DAY_LOCKED', 'Ngày đã khóa, muốn đổi hãy báo quản lý', { dates: locked });
      }
      const blocked = changed.flatMap((day) =>
        this.droppedWithOrders(day.date, values.get(day.date) ?? EMPTY, day, held),
      );
      if (blocked.length) {
        throw new ApiError(409, 'SHIFT_HAS_ORDERS', 'Ca này đã có đơn, báo quản lý để chia lại', { shifts: blocked });
      }
      for (const day of changed) {
        await this.writeDay(tx, userId, day.date, values.get(day.date), toValue(day), userId);
      }
      await this.markSubmitted(tx, userId, input.weekStart, userId);
      return this.weekResponse(tx, userId, input.weekStart, now);
    });
  }

  private async courierOrThrow(tx: Tx, userId: string) {
    const user = await tx.user.findUnique({ where: { id: userId } });
    if (!user || user.role !== 'COURIER') throw new ApiError(404, 'NOT_FOUND', 'Không tìm thấy nhân viên giao hàng');
  }

  /**
   * Quản lý sửa một ngày (`PUT /schedules/:userId/days/:date`): không bị giờ khóa; không bỏ được ca đang có đơn.
   * Trả lịch tuần chứa ngày đó cho trang quản lý; `changed` cho biết ngày có đổi không (để báo nhân viên).
   */
  async saveDayByManager(userId: string, input: DayInput, actorId: string) {
    const weekStart = weekStartOf(input.date);
    const changed = await this.prisma.$transaction(async (tx) => {
      await this.courierOrThrow(tx, userId);
      await tx.$queryRaw`SELECT id FROM users WHERE id = ${userId}::uuid FOR UPDATE`;
      const values = await this.dayValues(tx, userId, weekStart);
      const before = values.get(input.date);
      const after = toValue(input);
      if (sameValue(before ?? EMPTY, after)) return [];
      const held = await this.heldOrders(tx, userId, input.date, input.date);
      const blocked = this.droppedWithOrders(input.date, before ?? EMPTY, after, held);
      if (blocked.length) {
        throw new ApiError(409, 'SHIFT_HAS_ORDERS', 'Ca này đã có đơn, chia lại đơn trước rồi mới bỏ được', {
          shifts: blocked,
        });
      }
      await this.writeDay(tx, userId, input.date, before, after, actorId);
      await this.markSubmittedIfMissing(tx, userId, weekStart, actorId);
      // Quản lý sửa thì báo nhân viên; lưu lại y như cũ thì không (FR-011).
      return [await this.notifications.enqueue(tx, userId, scheduleChanged({ weekStart, date: input.date }))];
    });
    this.notifications.dispatch(changed);
    return { changed: changed.length > 0, weekStart, week: await this.managerWeek(weekStart) };
  }

  /** "Điền nhanh": bật hai ca cả 7 ngày, giữ ghi chú (`POST /schedules/:userId/fill`). */
  async fillWeek(userId: string, weekStart: string, actorId: string) {
    const changed = await this.prisma.$transaction(async (tx) => {
      await this.courierOrThrow(tx, userId);
      await tx.$queryRaw`SELECT id FROM users WHERE id = ${userId}::uuid FOR UPDATE`;
      const values = await this.dayValues(tx, userId, weekStart);
      let any = false;
      for (const date of daysOf(weekStart)) {
        const before = values.get(date);
        const after = {
          morning: true,
          afternoon: true,
          note: before?.note ?? '',
        };
        if (sameValue(before ?? EMPTY, after)) continue;
        await this.writeDay(tx, userId, date, before, after, actorId);
        any = true;
      }
      await this.markSubmittedIfMissing(tx, userId, weekStart, actorId);
      return any ? [await this.notifications.enqueue(tx, userId, scheduleChanged({ weekStart }))] : [];
    });
    this.notifications.dispatch(changed);
    return { changed: changed.length > 0, week: await this.managerWeek(weekStart) };
  }

  /** Quản lý sửa thì tuần coi như đã đăng ký; giữ giờ gửi của nhân viên nếu đã có. */
  private async markSubmittedIfMissing(tx: Tx, userId: string, weekStart: string, actorId: string) {
    const key = { userId_weekStart: { userId, weekStart: asDate(weekStart) } };
    if (await tx.workWeek.findUnique({ where: key })) return;
    await tx.workWeek.create({
      data: {
        userId,
        weekStart: asDate(weekStart),
        submittedAt: new Date(),
        submittedById: actorId,
      },
    });
  }

  // ---------- chia đơn theo lịch (US3) ----------

  /** Ngày đăng ký và tuần đã gửi của các nhân viên cho những ngày đã cho. */
  private async coverage(db: Tx | PrismaService, userIds: string[], dates: string[]) {
    const weeks = [...new Set(dates.map(weekStartOf))];
    const [submitted, days] = await Promise.all([
      db.workWeek.findMany({
        where: {
          userId: { in: userIds },
          weekStart: { in: weeks.map(asDate) },
        },
        select: { userId: true, weekStart: true },
      }),
      db.workDay.findMany({
        where: { userId: { in: userIds }, day: { in: dates.map(asDate) } },
        select: { userId: true, day: true, morning: true, afternoon: true },
      }),
    ]);
    const sent = new Set(submitted.map((row) => `${row.userId}|${dateOf(row.weekStart)}`));
    const byDay = new Map(days.map((row) => [`${row.userId}|${dateOf(row.day)}`, row]));
    return {
      registered: (userId: string, date: string) => sent.has(`${userId}|${weekStartOf(date)}`),
      covered: (userId: string, date: string, shift: Shift) =>
        sent.has(`${userId}|${weekStartOf(date)}`) && covers(byDay.get(`${userId}|${date}`) ?? null, shift),
    };
  }

  /**
   * Đơn mà nhân viên không đăng ký ca (hoặc chưa gửi lịch tuần đó), để chặn chia đơn, chia lại và đổi ngày giờ
   * đơn đang giữ (FR-013..FR-015).
   */
  async conflicts(
    db: Tx | PrismaService,
    userId: string,
    orders: Array<{
      id: string;
      number: number;
      ceremonyDate: Date;
      ceremonyTime: string | null;
    }>,
  ) {
    if (!orders.length) return [];
    const coverage = await this.coverage(
      db,
      [userId],
      orders.map((order) => dateOf(order.ceremonyDate)),
    );
    return orders
      .map((order) => ({
        orderId: order.id,
        code: orderCode(order.number),
        date: dateOf(order.ceremonyDate),
        shift: shiftOf(order.ceremonyTime),
      }))
      .filter((row) => !coverage.covered(userId, row.date, row.shift));
  }

  /**
   * Như [conflicts] nhưng ném lỗi 409 `SCHEDULE_CONFLICT` khi có đơn vướng, kèm câu báo nêu tên, ca, ngày:
   * chia đơn ("… không đăng ký ca của 1 đơn: DH000153 (ca chiều 16/11). …") hoặc sửa đơn đang giữ
   * ("… không đăng ký ca chiều 16/11. Sửa lịch hoặc chia lại trước.", contracts/ui.md).
   */
  async assertCovers(
    db: Tx | PrismaService,
    userId: string,
    orders: Array<{ id: string; number: number; ceremonyDate: Date; ceremonyTime: string | null }>,
    action: 'assign' | 'update' = 'assign',
  ) {
    const conflicts = await this.conflicts(db, userId, orders);
    if (!conflicts.length) return;
    const user = await db.user.findUnique({ where: { id: userId }, select: { fullName: true } });
    const name = user?.fullName ?? 'Nhân viên';
    const when = (row: (typeof conflicts)[number]) => {
      const [, m, d] = row.date.split('-').map(Number);
      return row.shift === 'DAY' ? `ngày ${d}/${m}` : `${SHIFT_NAMES[row.shift]} ${d}/${m}`;
    };
    const message =
      action === 'update'
        ? conflicts[0].shift === 'DAY'
          ? `${name} không có ca nào ${when(conflicts[0])}. Sửa lịch hoặc chia lại trước.`
          : `${name} không đăng ký ${when(conflicts[0])}. Sửa lịch hoặc chia lại trước.`
        : `${name} không đăng ký ca của ${conflicts.length} đơn: ` +
          `${conflicts.map((row) => `${row.code} (${when(row)})`).join(', ')}. Sửa lịch ở mục Lịch làm việc trước.`;
    throw new ApiError(409, 'SCHEDULE_CONFLICT', message, { conflicts });
  }

  /** Nhãn lịch của từng nhân viên so với các đơn đang chọn trong hộp chia đơn (contracts/api.md). */
  async assigneeLabels(userIds: string[], orders: Array<{ ceremonyDate: Date; ceremonyTime: string | null }>) {
    const order: Record<Shift, number> = { MORNING: 0, AFTERNOON: 1, DAY: 2 };
    const needs = [
      ...new Map(
        orders.map((row) => {
          const need = {
            date: dateOf(row.ceremonyDate),
            shift: shiftOf(row.ceremonyTime),
          };
          return [`${need.date}|${need.shift}`, need] as const;
        }),
      ).values(),
    ].sort((a, b) => a.date.localeCompare(b.date) || order[a.shift] - order[b.shift]);
    const coverage = await this.coverage(
      this.prisma,
      userIds,
      needs.map((need) => need.date),
    );
    return new Map(
      userIds.map((userId) => {
        const missing = needs.filter((need) => !coverage.covered(userId, need.date, need.shift));
        const unregistered = needs.some((need) => !coverage.registered(userId, need.date));
        const state = unregistered ? 'UNREGISTERED' : missing.length ? 'MISSING' : 'OK';
        return [userId, { state, missing }] as const;
      }),
    );
  }
}

function toValue(day: DayInput): DayValue {
  return { morning: day.morning, afternoon: day.afternoon, note: day.note };
}
