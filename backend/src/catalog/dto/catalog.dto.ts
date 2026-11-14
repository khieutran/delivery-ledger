import {
  asObject,
  invalidInput,
  money,
  optionalBoolean,
  optionalText,
  positiveInteger,
  requiredText,
} from '../../common/input';
import { ApiError } from '../../common/api-error';
import type { Package, PackageItem } from '../../generated/prisma/client';

export interface PackageInput {
  name: string;
  priceVnd: number;
  items: ItemInput[];
}

export interface PackageUpdate {
  name?: string;
  priceVnd?: number;
  isActive?: boolean;
  items?: ItemInput[];
}

/** Hàng chuẩn của gói: tối đa 40 món, số lượng 1–999 (specs/013 FR-001, data-model). */
const MAX_PACKAGE_ITEMS = 40;
const MAX_QUANTITY = 999;

export interface ItemInput {
  name: string;
  unit: string;
  quantity: number;
  note: string;
}

export interface TemplateInput {
  name: string;
}

export interface TemplateUpdate {
  name?: string;
  isActive?: boolean;
}

export function parsePackageInput(body: unknown): PackageInput {
  const input = asObject(body);
  return {
    name: requiredText(input.name, 'Tên gói'),
    priceVnd: money(input.priceVnd, 'Giá'),
    items: parsePackageItems(input.items ?? []),
  };
}

export function parsePackageUpdate(body: unknown): PackageUpdate {
  const input = asObject(body);
  const update: PackageUpdate = {
    ...(input.name === undefined ? {} : { name: requiredText(input.name, 'Tên gói') }),
    ...(input.priceVnd === undefined ? {} : { priceVnd: money(input.priceVnd, 'Giá') }),
    ...(input.isActive === undefined ? {} : { isActive: optionalBoolean(input.isActive, 'Trạng thái') }),
    ...(input.items === undefined ? {} : { items: parsePackageItems(input.items) }),
  };
  if (Object.keys(update).length === 0) throw invalidInput('Không có gì để cập nhật');
  return update;
}

function parsePackageItems(value: unknown): ItemInput[] {
  const items = parseItems(value);
  if (items.length > MAX_PACKAGE_ITEMS) throw invalidInput(`Gói tối đa ${MAX_PACKAGE_ITEMS} món hàng chuẩn`);
  if (items.some((item) => item.quantity > MAX_QUANTITY)) throw invalidInput(`Số lượng tối đa ${MAX_QUANTITY}`);
  return items;
}

/** Mẫu bày trí không còn hàng hóa (specs/013 R1): client cũ gửi lên thì báo rõ, không âm thầm bỏ. */
function rejectItems(input: Record<string, unknown>): void {
  if (input.items !== undefined) throw new ApiError(400, 'ITEMS_MOVED', 'Hàng hóa giờ nằm ở gói');
}

export function parseItems(value: unknown): ItemInput[] {
  if (!Array.isArray(value)) throw invalidInput('Danh sách hàng hóa không hợp lệ');
  return value.map((raw) => {
    const item = asObject(raw);
    return {
      name: requiredText(item.name, 'Tên hàng'),
      unit: requiredText(item.unit, 'Đơn vị tính'),
      quantity: positiveInteger(item.quantity, 'Số lượng'),
      note: optionalText(item.note, 'Ghi chú'),
    };
  });
}

export function parseTemplateInput(body: unknown): TemplateInput {
  const input = asObject(body);
  rejectItems(input);
  return { name: requiredText(input.name, 'Tên mẫu') };
}

export function parseTemplateUpdate(body: unknown): TemplateUpdate {
  const input = asObject(body);
  rejectItems(input);
  const update: TemplateUpdate = {
    ...(input.name === undefined ? {} : { name: requiredText(input.name, 'Tên mẫu') }),
    ...(input.isActive === undefined ? {} : { isActive: optionalBoolean(input.isActive, 'Trạng thái') }),
  };
  if (Object.keys(update).length === 0) throw invalidInput('Không có gì để cập nhật');
  return update;
}

export function toPackageResponse(item: Package & { items: PackageItem[] }) {
  return {
    id: item.id,
    name: item.name,
    priceVnd: item.priceVnd,
    isActive: item.isActive,
    items: item.items.map(toItemResponse),
  };
}

export function toItemResponse(item: Pick<PackageItem, 'name' | 'unit' | 'quantity' | 'note'>) {
  return { name: item.name, unit: item.unit, quantity: item.quantity, note: item.note };
}
