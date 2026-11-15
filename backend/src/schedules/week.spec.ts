import {
  addDays,
  covers,
  isLocked,
  lockedAt,
  shiftOf,
  todayVn,
  weekStartOf,
  weeksForCourier,
} from "./week";

// Giờ Việt Nam là UTC+7, không có giờ mùa hè (specs/014 research R2). Chạy cả với TZ=UTC.
const vn = (date: string, time: string) => new Date(`${date}T${time}:00+07:00`);

describe("week (specs/014 R2–R4)", () => {
  it("weekStartOf trả thứ Hai; Chủ nhật thuộc tuần trước nó", () => {
    expect(weekStartOf("2026-11-16")).toBe("2026-11-16");
    expect(weekStartOf("2026-11-19")).toBe("2026-11-16");
    expect(weekStartOf("2026-11-22")).toBe("2026-11-16");
    expect(weekStartOf("2026-11-15")).toBe("2026-11-09");
    expect(weekStartOf("2027-01-01")).toBe("2026-12-28");
  });

  it("todayVn theo giờ Việt Nam, kể cả khi UTC còn hôm trước", () => {
    expect(todayVn(new Date("2026-11-15T17:30:00Z"))).toBe("2026-11-16");
    expect(todayVn(new Date("2026-11-15T16:59:00Z"))).toBe("2026-11-15");
  });

  it("weeksForCourier: tuần này và tuần kế tiếp", () => {
    expect(weeksForCourier(vn("2026-11-15", "09:00"))).toEqual([
      "2026-11-09",
      "2026-11-16",
    ]);
    expect(weeksForCourier(vn("2026-11-16", "00:30"))).toEqual([
      "2026-11-16",
      "2026-11-23",
    ]);
  });

  it("khóa lúc 12:00 hôm trước theo giờ Việt Nam", () => {
    expect(lockedAt("2026-11-17").toISOString()).toBe(
      "2026-11-16T05:00:00.000Z",
    );
    expect(isLocked("2026-11-17", vn("2026-11-16", "11:59"))).toBe(false);
    expect(isLocked("2026-11-17", vn("2026-11-16", "12:00"))).toBe(true);
    expect(isLocked("2026-11-16", vn("2026-11-16", "08:00"))).toBe(true);
    expect(isLocked("2026-11-18", vn("2026-11-16", "12:30"))).toBe(false);
  });

  it("shiftOf: trước 12:00 ca sáng, còn lại ca chiều, không giờ cả ngày", () => {
    expect(shiftOf("08:30")).toBe("MORNING");
    expect(shiftOf("11:59")).toBe("MORNING");
    expect(shiftOf("12:00")).toBe("AFTERNOON");
    expect(shiftOf("18:30")).toBe("AFTERNOON");
    expect(shiftOf(null)).toBe("DAY");
    expect(shiftOf("")).toBe("DAY");
  });

  it("covers: ca cả ngày cần ít nhất một ca", () => {
    expect(covers({ morning: true, afternoon: false }, "MORNING")).toBe(true);
    expect(covers({ morning: true, afternoon: false }, "AFTERNOON")).toBe(
      false,
    );
    expect(covers({ morning: false, afternoon: true }, "DAY")).toBe(true);
    expect(covers({ morning: false, afternoon: false }, "DAY")).toBe(false);
    expect(covers(null, "MORNING")).toBe(false);
  });

  it("addDays theo lịch, không lệch múi giờ", () => {
    expect(addDays("2026-11-16", 6)).toBe("2026-11-22");
    expect(addDays("2026-12-31", 1)).toBe("2027-01-01");
    expect(addDays("2026-11-16", -1)).toBe("2026-11-15");
  });
});
