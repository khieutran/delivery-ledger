/**
 * Tuần, ngày khóa và ca của đơn theo giờ Việt Nam (specs/014 research R2–R4).
 * Việt Nam là UTC+7, không có giờ mùa hè, nên đổi tường minh bằng phép cộng 7 giờ; không phụ thuộc TZ của máy.
 */
const VN_OFFSET_MS = 7 * 3600_000;
const DAY_MS = 24 * 3600_000;

export type Shift = "MORNING" | "AFTERNOON" | "DAY";

/** Ngày dạng YYYY-MM-DD thành mốc 00:00 UTC của ngày đó (chỉ dùng để tính lịch). */
function utcMidnight(day: string): number {
  return Date.parse(`${day}T00:00:00.000Z`);
}

function format(ms: number): string {
  return new Date(ms).toISOString().slice(0, 10);
}

export function addDays(day: string, count: number): string {
  return format(utcMidnight(day) + count * DAY_MS);
}

/** Thứ Hai của tuần chứa ngày đó; Chủ nhật thuộc tuần trước nó. */
export function weekStartOf(day: string): string {
  const weekday = new Date(utcMidnight(day)).getUTCDay(); // 0 = Chủ nhật
  return addDays(day, -((weekday + 6) % 7));
}

/** Bảy ngày của tuần bắt đầu từ thứ Hai. */
export function daysOf(weekStart: string): string[] {
  return Array.from({ length: 7 }, (_, index) => addDays(weekStart, index));
}

/** Hôm nay theo lịch Việt Nam. */
export function todayVn(now: Date): string {
  return format(now.getTime() + VN_OFFSET_MS);
}

/** Tuần nhân viên được xem và đăng ký: tuần này và tuần kế tiếp. */
export function weeksForCourier(now: Date): [string, string] {
  const current = weekStartOf(todayVn(now));
  return [current, addDays(current, 7)];
}

/** Ngày khóa với nhân viên lúc 12:00 hôm trước, giờ Việt Nam (research R3). */
export function lockedAt(day: string): Date {
  return new Date(utcMidnight(day) - DAY_MS + 12 * 3600_000 - VN_OFFSET_MS);
}

export function isLocked(day: string, now: Date): boolean {
  return now.getTime() >= lockedAt(day).getTime();
}

/** Ca của đơn theo giờ có mặt: trước 12:00 ca sáng, còn lại ca chiều, không giờ là cả ngày (research R4). */
export function shiftOf(ceremonyTime: string | null): Shift {
  if (!ceremonyTime) return "DAY";
  return ceremonyTime < "12:00" ? "MORNING" : "AFTERNOON";
}

/** Ngày đăng ký có phủ ca đó không; ca cả ngày cần ít nhất một ca. */
export function covers(
  day: { morning: boolean; afternoon: boolean } | null,
  shift: Shift,
): boolean {
  if (!day) return false;
  if (shift === "MORNING") return day.morning;
  if (shift === "AFTERNOON") return day.afternoon;
  return day.morning || day.afternoon;
}
