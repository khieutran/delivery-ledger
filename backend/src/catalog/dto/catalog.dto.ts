import {
  asObject,
  invalidInput,
  money,
  optionalBoolean,
  optionalText,
  positiveInteger,
  requiredText,
} from '../../common/input';
import type { Package, TemplateItem } from '../../generated/prisma/client';

export interface PackageInput {
  name: string;
  priceVnd: number;
}

export interface PackageUpdate {
  name?: string;
  priceVnd?: number;
  isActive?: boolean;
}

export interface ItemInput {
  name: string;
  unit: string;
  quantity: number;
  note: string;
}

export interface TemplateInput {
  name: string;
  items: ItemInput[];
}

export interface TemplateUpdate {
  name?: string;
  isActive?: boolean;
  items?: ItemInput[];
}

export function parsePackageInput(body: unknown): PackageInput {
  const input = asObject(body);
  return { name: requiredText(input.name, 'Tên gói'), priceVnd: money(input.priceVnd, 'Giá') };
}

export function parsePackageUpdate(body: unknown): PackageUpdate {
  const input = asObject(body);
  const update: PackageUpdate = {
    ...(input.name === undefined ? {} : { name: requiredText(input.name, 'Tên gói') }),
    ...(input.priceVnd === undefined ? {} : { priceVnd: money(input.priceVnd, 'Giá') }),
    ...(input.isActive === undefined ? {} : { isActive: optionalBoolean(input.isActive, 'Trạng thái') }),
  };
  if (Object.keys(update).length === 0) throw invalidInput('Không có gì để cập nhật');
  return update;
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
  return { name: requiredText(input.name, 'Tên mẫu'), items: parseItems(input.items ?? []) };
}

export function parseTemplateUpdate(body: unknown): TemplateUpdate {
  const input = asObject(body);
  const update: TemplateUpdate = {
    ...(input.name === undefined ? {} : { name: requiredText(input.name, 'Tên mẫu') }),
    ...(input.isActive === undefined ? {} : { isActive: optionalBoolean(input.isActive, 'Trạng thái') }),
    ...(input.items === undefined ? {} : { items: parseItems(input.items) }),
  };
  if (Object.keys(update).length === 0) throw invalidInput('Không có gì để cập nhật');
  return update;
}

export function toPackageResponse(item: Package) {
  return { id: item.id, name: item.name, priceVnd: item.priceVnd, isActive: item.isActive };
}

export function toItemResponse(item: Pick<TemplateItem, 'name' | 'unit' | 'quantity' | 'note'>) {
  return { name: item.name, unit: item.unit, quantity: item.quantity, note: item.note };
}
