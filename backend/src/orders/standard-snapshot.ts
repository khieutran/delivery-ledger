import { Prisma } from '../generated/prisma/client';
import { type DiffedItem, diffItems, type DiffItem } from './item-diff';

type Tx = Prisma.TransactionClient;

/** Bản chụp hàng chuẩn của gói lưu cùng đơn (`orders.standard_items`, specs/013 R2). */
export interface StandardSnapshot {
  packageName: string;
  priceVnd: number;
  items: DiffItem[];
}

/** Chụp hàng chuẩn hiện tại của gói; không có gói thì `null`. Máy chủ tự đọc, không tin client. */
export async function takeSnapshot(tx: Tx, packageId: string | null): Promise<StandardSnapshot | null> {
  if (!packageId) return null;
  const pkg = await tx.package.findUnique({
    where: { id: packageId },
    include: { items: { orderBy: { position: 'asc' } } },
  });
  if (!pkg) return null;
  return {
    packageName: pkg.name,
    priceVnd: pkg.priceVnd,
    items: pkg.items.map(({ name, unit, quantity, note }) => ({ name, unit, quantity, note })),
  };
}

/** Giá trị ghi vào cột JSONB: `DbNull` để cột thật sự là NULL. */
export function snapshotColumn(snapshot: StandardSnapshot | null) {
  return snapshot === null ? Prisma.DbNull : (snapshot as unknown as Prisma.InputJsonValue);
}

function readSnapshot(value: Prisma.JsonValue | null): StandardSnapshot | null {
  if (!value || typeof value !== 'object' || Array.isArray(value)) return null;
  const snapshot = value as unknown as StandardSnapshot;
  return Array.isArray(snapshot.items) ? snapshot : null;
}

/**
 * Hàng hóa của đơn kèm nhãn so sánh và `itemDiff` (contracts/api.md). Đơn cũ hoặc không có gói:
 * mọi món `change: null`, `itemDiff: null`.
 */
export function withItemDiff(
  standardItems: Prisma.JsonValue | null,
  items: DiffItem[],
): { items: DiffedItem[]; itemDiff: Record<string, unknown> | null } {
  const snapshot = readSnapshot(standardItems);
  const diff = snapshot ? diffItems(snapshot.items, items) : null;
  if (!snapshot || !diff) return { items: items.map((item) => ({ ...item, change: null })), itemDiff: null };
  return {
    items: diff.items,
    itemDiff: {
      standardPackageName: snapshot.packageName,
      standardPriceVnd: snapshot.priceVnd,
      standardItems: snapshot.items,
      removedItems: diff.removedItems,
      added: diff.added,
      removed: diff.removed,
      changed: diff.changed,
      matchesStandard: diff.matchesStandard,
    },
  };
}
