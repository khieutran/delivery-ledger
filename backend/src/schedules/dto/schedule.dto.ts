import { ApiError } from "../../common/api-error";
import { asObject, invalidInput } from "../../common/input";
import { daysOf, weekStartOf } from "../week";

/** Ghi chú của một ngày tối đa 200 ký tự (spec FR-001). */
export const MAX_NOTE = 200;
const DATE = /^\d{4}-\d{2}-\d{2}$/;

export interface DayInput {
  date: string;
  morning: boolean;
  afternoon: boolean;
  note: string;
}

export interface CourierWeekInput {
  weekStart: string;
  baseVersion: string | null;
  days: DayInput[];
}

export const weekOutOfRange = () =>
  new ApiError(
    400,
    "WEEK_OUT_OF_RANGE",
    "Chỉ xem và đăng ký được tuần này và tuần kế tiếp",
  );

/** Ngày dạng YYYY-MM-DD có thật; sai thì 400. */
export function parseDate(value: unknown, label = "Ngày"): string {
  if (typeof value !== "string" || !DATE.test(value))
    throw invalidInput(`${label} không hợp lệ`);
  const parsed = new Date(`${value}T00:00:00Z`);
  if (
    Number.isNaN(parsed.getTime()) ||
    parsed.toISOString().slice(0, 10) !== value
  ) {
    throw invalidInput(`${label} không hợp lệ`);
  }
  return value;
}

/** Thứ Hai dạng YYYY-MM-DD; sai thì 400. */
export function parseWeekStart(value: unknown): string {
  const day = parseDate(value, "Tuần");
  if (weekStartOf(day) !== day)
    throw invalidInput("Tuần phải bắt đầu từ thứ Hai");
  return day;
}

export function parseDay(value: unknown, date?: string): DayInput {
  const input = asObject(value);
  const day = parseDate(date ?? input.date);
  if (
    typeof input.morning !== "boolean" ||
    typeof input.afternoon !== "boolean"
  ) {
    throw invalidInput("Ca sáng, ca chiều phải là có hoặc không");
  }
  const note =
    input.note === undefined || input.note === null ? "" : input.note;
  if (typeof note !== "string") throw invalidInput("Ghi chú không hợp lệ");
  const trimmed = note.trim();
  if (trimmed.length > MAX_NOTE)
    throw invalidInput(`Ghi chú tối đa ${MAX_NOTE} ký tự`);
  return {
    date: day,
    morning: input.morning,
    afternoon: input.afternoon,
    note: trimmed,
  };
}

/** Thân `PUT /me/schedule`: đủ 7 ngày đúng của tuần (contracts/api.md). */
export function parseCourierWeek(body: unknown): CourierWeekInput {
  const input = asObject(body);
  const weekStart = parseWeekStart(input.weekStart);
  const baseVersion = input.baseVersion;
  if (
    baseVersion !== null &&
    baseVersion !== undefined &&
    typeof baseVersion !== "string"
  ) {
    throw invalidInput("Phiên bản lịch không hợp lệ");
  }
  if (!Array.isArray(input.days))
    throw invalidInput("Thiếu các ngày trong tuần");
  const days = input.days.map((day) => parseDay(day));
  const expected = daysOf(weekStart);
  if (
    days.length !== 7 ||
    days.some((day, index) => day.date !== expected[index])
  ) {
    throw invalidInput("Cần đủ 7 ngày của tuần, từ thứ Hai tới Chủ nhật");
  }
  return {
    weekStart,
    baseVersion: (baseVersion as string | null | undefined) ?? null,
    days,
  };
}
