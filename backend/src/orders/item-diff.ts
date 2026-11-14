/** Một món hàng: dùng cho hàng chuẩn của gói, bản chụp trong đơn và hàng hóa của đơn. */
export interface DiffItem {
  name: string;
  unit: string;
  quantity: number;
  note: string;
}

export type ItemChange = 'ADDED' | 'CHANGED' | null;

export interface DiffedItem extends DiffItem {
  change: ItemChange;
  fromQuantity?: number;
  fromUnit?: string;
}

export interface ItemDiff {
  items: DiffedItem[];
  removedItems: DiffItem[];
  added: number;
  removed: number;
  changed: number;
  matchesStandard: boolean;
}

/** Khóa khớp món: tên dạng NFC, chữ thường, gộp khoảng trắng. Giữ dấu vì "Hoa" và "Họa" khác nhau. */
function key(name: string): string {
  return name.normalize('NFC').toLowerCase().trim().replace(/\s+/g, ' ');
}

/**
 * So hàng hóa của đơn với bản chụp hàng chuẩn (specs/013 R2).
 * Món trùng tên khớp lần lượt theo thứ tự; `standard = null` (đơn cũ, không gói) thì không so sánh.
 */
export function diffItems(standard: DiffItem[] | null, items: DiffItem[]): ItemDiff | null {
  if (standard === null) return null;
  const pool = new Map<string, number[]>();
  standard.forEach((row, index) => {
    const k = key(row.name);
    pool.set(k, [...(pool.get(k) ?? []), index]);
  });
  const used = new Set<number>();
  const diffed: DiffedItem[] = items.map((row) => {
    const index = pool.get(key(row.name))?.shift();
    if (index === undefined) return { ...row, change: 'ADDED' };
    used.add(index);
    const base = standard[index];
    if (base.quantity === row.quantity && base.unit === row.unit) return { ...row, change: null };
    return { ...row, change: 'CHANGED', fromQuantity: base.quantity, fromUnit: base.unit };
  });
  const removedItems = standard.filter((_, index) => !used.has(index));
  const added = diffed.filter((row) => row.change === 'ADDED').length;
  const changed = diffed.filter((row) => row.change === 'CHANGED').length;
  return {
    items: diffed,
    removedItems,
    added,
    removed: removedItems.length,
    changed,
    matchesStandard: added === 0 && changed === 0 && removedItems.length === 0,
  };
}
