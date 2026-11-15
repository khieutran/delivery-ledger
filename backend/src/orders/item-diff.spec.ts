import { diffItems, type DiffItem } from './item-diff';

const item = (name: string, quantity = 1, unit = 'mâm', note = ''): DiffItem => ({ name, unit, quantity, note });

const STANDARD = [item('Trái cây'), item('Hoa cúng', 1, 'bình'), item('Nhang đèn', 1, 'bộ')];

describe('diffItems (specs/013 R2, FR-004)', () => {
  it('đúng chuẩn: không nhãn, matchesStandard', () => {
    const diff = diffItems(STANDARD, STANDARD)!;
    expect(diff.items.map((row) => row.change)).toEqual([null, null, null]);
    expect(diff.removedItems).toEqual([]);
    expect(diff).toMatchObject({ added: 0, removed: 0, changed: 0, matchesStandard: true });
  });

  it('thêm, bớt, đổi số lượng cùng lúc', () => {
    const order = [item('Trái cây', 2), item('Nhang đèn', 1, 'bộ'), item('Xôi gấc', 1, 'đĩa')];
    const diff = diffItems(STANDARD, order)!;
    expect(diff.items).toEqual([
      { ...item('Trái cây', 2), change: 'CHANGED', fromQuantity: 1, fromUnit: 'mâm' },
      { ...item('Nhang đèn', 1, 'bộ'), change: null },
      { ...item('Xôi gấc', 1, 'đĩa'), change: 'ADDED' },
    ]);
    expect(diff.removedItems).toEqual([item('Hoa cúng', 1, 'bình')]);
    expect(diff).toMatchObject({ added: 1, removed: 1, changed: 1, matchesStandard: false });
  });

  it('đổi đơn vị cũng là đổi', () => {
    const diff = diffItems([item('Trái cây', 1, 'mâm')], [item('Trái cây', 1, 'đĩa')])!;
    expect(diff.items[0]).toMatchObject({ change: 'CHANGED', fromQuantity: 1, fromUnit: 'mâm' });
    expect(diff.changed).toBe(1);
  });

  it('khác hoa thường và khoảng trắng thừa vẫn khớp; khác dấu thì không', () => {
    const diff = diffItems([item('Trái cây'), item('Hoa')], [item('  trái   CÂY '), item('Họa')])!;
    expect(diff.items.map((row) => row.change)).toEqual([null, 'ADDED']);
    expect(diff.removedItems.map((row) => row.name)).toEqual(['Hoa']);
  });

  it('tên trùng khớp lần lượt theo thứ tự', () => {
    const diff = diffItems([item('Xôi', 1), item('Xôi', 2)], [item('Xôi', 1), item('Xôi', 2), item('Xôi', 3)])!;
    expect(diff.items.map((row) => row.change)).toEqual([null, null, 'ADDED']);
    expect(diff.removed).toBe(0);
  });

  it('món bớt giữ thứ tự chuẩn', () => {
    const diff = diffItems(STANDARD, [item('Nhang đèn', 1, 'bộ')])!;
    expect(diff.removedItems.map((row) => row.name)).toEqual(['Trái cây', 'Hoa cúng']);
  });

  it('chuẩn rỗng: mọi món là thêm', () => {
    const diff = diffItems([], [item('Trái cây')])!;
    expect(diff).toMatchObject({ added: 1, removed: 0, matchesStandard: false });
  });

  it('không có bản chụp chuẩn thì trả null', () => {
    expect(diffItems(null, [item('Trái cây')])).toBeNull();
  });
});
