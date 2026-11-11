import { asObject, invalidInput, optionalText, UUID } from '../../common/input';

export interface ReconciliationInput {
  id: string;
  orderIds: string[];
  receivedVnd: number;
  note: string;
  transfersChecked: true;
}

/** Danh sách mã đơn được tick: 1–200 mã, không trùng. */
export function parseOrderIds(value: unknown): string[] {
  if (!Array.isArray(value) || value.length < 1 || value.length > 200) {
    throw invalidInput('Chọn từ 1 tới 200 đơn');
  }
  if (!value.every((id) => typeof id === 'string' && UUID.test(id))) throw invalidInput('Mã đơn không hợp lệ');
  return [...new Set((value as string[]).map((id) => id.toLowerCase()))];
}

export function parseReconciliationInput(body: unknown): ReconciliationInput {
  const input = asObject(body);
  if (typeof input.id !== 'string' || !UUID.test(input.id)) throw invalidInput('Mã phiếu không hợp lệ');
  const orderIds = parseOrderIds(input.orderIds);
  const received = input.receivedVnd;
  // Số âm: công ty trả nhân viên (tiền công lớn hơn tiền mặt).
  if (typeof received !== 'number' || !Number.isSafeInteger(received)) {
    throw invalidInput('Tiền mặt thực nhận phải là số nguyên VND');
  }
  if (input.transfersChecked !== true) throw invalidInput('Cần xác nhận đã đối chiếu chuyển khoản với sao kê');
  const note = optionalText(input.note, 'Ghi chú');
  if (note.length > 200) throw invalidInput('Ghi chú tối đa 200 ký tự');
  return { id: input.id.toLowerCase(), orderIds, receivedVnd: received, note, transfersChecked: true };
}
