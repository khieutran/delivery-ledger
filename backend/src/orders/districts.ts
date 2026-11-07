/** Quận/huyện cũ của TP.HCM, khớp `specs/005-order-intake/contracts/districts.json`. */
export const DISTRICTS = [
  "Quận 1",
  "Quận 3",
  "Quận 4",
  "Quận 5",
  "Quận 6",
  "Quận 7",
  "Quận 8",
  "Quận 10",
  "Quận 11",
  "Quận 12",
  "Bình Thạnh",
  "Gò Vấp",
  "Phú Nhuận",
  "Tân Bình",
  "Tân Phú",
  "Bình Tân",
  "Thủ Đức",
  "Bình Chánh",
  "Hóc Môn",
  "Củ Chi",
  "Nhà Bè",
  "Cần Giờ",
  "Khác",
  "Chưa rõ",
] as const;

export type District = (typeof DISTRICTS)[number];

export const UNKNOWN_DISTRICT: District = "Chưa rõ";

/** Quận 2 và Quận 9 đã nhập vào Thủ Đức. */
const MERGED: Record<string, District> = { "2": "Thủ Đức", "9": "Thủ Đức" };

function plain(value: string): string {
  return value
    .normalize("NFD")
    .replace(/[̀-ͯ]/g, "")
    .replace(/đ/g, "d")
    .replace(/Đ/g, "D")
    .toLowerCase()
    .replace(/[.,]/g, " ")
    .replace(/\s+/g, " ")
    .trim();
}

/** Bỏ tiền tố như "quận", "q", "huyện", "h", "tp", "thành phố". */
function core(value: string): string {
  return plain(value)
    .replace(/^(thanh pho|tp|quan|huyen|q|h)\s*/, "")
    .replace(/\s+/g, " ")
    .trim();
}

const BY_CORE = new Map<string, District>(
  DISTRICTS.map((district) => [core(district), district]),
);

export function isDistrict(value: unknown): value is District {
  return (
    typeof value === "string" &&
    (DISTRICTS as readonly string[]).includes(value)
  );
}

/** Tên không nhận ra luôn ra "Chưa rõ". */
export function normalizeDistrict(value: string): District {
  const key = core(value);
  if (!key) return UNKNOWN_DISTRICT;
  if (/^\d+$/.test(key)) {
    const number = String(Number(key));
    return MERGED[number] ?? BY_CORE.get(number) ?? UNKNOWN_DISTRICT;
  }
  return BY_CORE.get(key) ?? UNKNOWN_DISTRICT;
}
