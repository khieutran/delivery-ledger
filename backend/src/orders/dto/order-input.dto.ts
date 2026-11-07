import { HttpException } from "@nestjs/common";
import { isValidPhone, normalizePhone } from "../../auth/validation";
import {
  asObject,
  invalidInput,
  money,
  optionalText,
  requiredText,
  UUID,
} from "../../common/input";
import type { order_source } from "../../generated/prisma/client";
import { type ItemInput, parseItems } from "../../catalog/dto/catalog.dto";
import { type District, isDistrict } from "../districts";
import { DATE } from "./order-query.dto";

export const MAX_IMPORT_ROWS = 500;
const TIME = /^([01]\d|2[0-3]):[0-5]\d$/;
const SOURCES: order_source[] = ["MANUAL", "MESSAGE", "EXCEL"];

export interface OrderInput {
  customerName: string;
  phones: string[];
  district: District;
  address: string;
  ceremonyDate: string;
  ceremonyTime: string | null;
  packageId: string | null;
  packageName: string;
  priceVnd: number;
  templateId: string | null;
  templateName: string;
  depositVnd: number;
  gifts: string;
  note: string;
  staffLabel: string;
  source: order_source;
  items: ItemInput[];
}

function phones(value: unknown): string[] {
  if (!Array.isArray(value) || value.length === 0)
    throw invalidInput("Cần ít nhất một số điện thoại");
  return value.map((raw) => {
    const phone = typeof raw === "string" ? normalizePhone(raw) : "";
    if (!isValidPhone(phone))
      throw invalidInput("Số điện thoại phải có 10 chữ số");
    return phone;
  });
}

function optionalId(value: unknown, label: string): string | null {
  if (value === undefined || value === null || value === "") return null;
  if (typeof value !== "string" || !UUID.test(value))
    throw invalidInput(`${label} không hợp lệ`);
  return value;
}

function ceremonyDate(value: unknown): string {
  if (
    typeof value !== "string" ||
    !DATE.test(value) ||
    Number.isNaN(Date.parse(value))
  ) {
    throw invalidInput("Ngày cúng phải có dạng YYYY-MM-DD");
  }
  return value;
}

function ceremonyTime(value: unknown): string | null {
  if (value === undefined || value === null || value === "") return null;
  if (typeof value !== "string" || !TIME.test(value))
    throw invalidInput("Giờ phải có dạng HH:mm");
  return value;
}

export function parseOrderInput(body: unknown): OrderInput {
  const input = asObject(body);
  if (!isDistrict(input.district))
    throw invalidInput("Quận/huyện không hợp lệ");
  if (!SOURCES.includes(input.source as order_source))
    throw invalidInput("Nguồn đơn không hợp lệ");
  const priceVnd = money(input.priceVnd, "Giá");
  const depositVnd =
    input.depositVnd === undefined ? 0 : money(input.depositVnd, "Tiền cọc");
  if (depositVnd > priceVnd) throw invalidInput("Tiền cọc lớn hơn giá");
  return {
    customerName: requiredText(input.customerName, "Tên khách"),
    phones: phones(input.phones),
    district: input.district,
    address: requiredText(input.address, "Địa chỉ"),
    ceremonyDate: ceremonyDate(input.ceremonyDate),
    ceremonyTime: ceremonyTime(input.ceremonyTime),
    packageId: optionalId(input.packageId, "Gói"),
    packageName: optionalText(input.packageName, "Tên gói"),
    priceVnd,
    templateId: optionalId(input.templateId, "Mẫu"),
    templateName: optionalText(input.templateName, "Tên mẫu"),
    depositVnd,
    gifts: optionalText(input.gifts, "Quà tặng"),
    note: optionalText(input.note, "Ghi chú"),
    staffLabel: optionalText(input.staffLabel, "Nhân viên"),
    source: input.source as order_source,
    items: parseItems(input.items ?? []),
  };
}

export interface ImportInput {
  fileName: string;
  rowCount: number;
  rows: OrderInput[];
}

export function parseImportInput(body: unknown): ImportInput {
  const input = asObject(body);
  if (!Array.isArray(input.rows) || input.rows.length === 0)
    throw invalidInput("Không có dòng nào để lưu");
  if (input.rows.length > MAX_IMPORT_ROWS)
    throw invalidInput(`Mỗi lần nhập tối đa ${MAX_IMPORT_ROWS} dòng`);
  const rowCount = input.rowCount;
  if (
    typeof rowCount !== "number" ||
    !Number.isSafeInteger(rowCount) ||
    rowCount < input.rows.length
  ) {
    throw invalidInput("Số dòng của file không hợp lệ");
  }
  const rows = input.rows.map((raw, index) => {
    try {
      return parseOrderInput(raw);
    } catch (error) {
      const message =
        error instanceof HttpException
          ? (error.getResponse() as { message: string }).message
          : "Dữ liệu không hợp lệ";
      throw new HttpException(
        {
          code: "VALIDATION_ERROR",
          message: `Dòng ${index + 1}: ${message}`,
          row: index,
        },
        400,
      );
    }
  });
  return { fileName: requiredText(input.fileName, "Tên file"), rowCount, rows };
}

export interface DuplicateCheck {
  rows: Array<{ phone: string; ceremonyDate: string }>;
}

export function parseDuplicateCheck(body: unknown): DuplicateCheck {
  const input = asObject(body);
  if (!Array.isArray(input.rows) || input.rows.length > MAX_IMPORT_ROWS)
    throw invalidInput("Danh sách dòng không hợp lệ");
  return {
    rows: input.rows.map((raw) => {
      const row = asObject(raw);
      return {
        phone: normalizePhone(requiredText(row.phone, "Số điện thoại")),
        ceremonyDate: ceremonyDate(row.ceremonyDate),
      };
    }),
  };
}
