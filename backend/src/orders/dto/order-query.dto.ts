import { invalidInput, UUID } from '../../common/input';
import type { order_status } from '../../generated/prisma/client';
import { type District, isDistrict } from '../districts';

export const DATE = /^\d{4}-\d{2}-\d{2}$/;

export interface OrderQuery {
  districts: District[];
  from?: string;
  to?: string;
  status?: order_status;
  /** Id nhân viên đang giữ đơn, hoặc `none` cho đơn chưa chia. */
  assignee?: string;
  /** Chỉ đơn bị nhân viên trả về chưa chia lại. */
  returned?: boolean;
  /** Chỉ đơn Sắp trễ hoặc Trễ (Phase 5). */
  late?: boolean;
  /** Chỉ đơn hoàn thành đã (true) hoặc chưa (false) thuộc phiếu đối soát (Phase 6). */
  reconciled?: boolean;
  q?: string;
  sort: 'date' | 'district' | 'price';
  order: 'asc' | 'desc';
}

function list(value: unknown): string[] {
  if (value === undefined) return [];
  return (Array.isArray(value) ? value : [value]).map(String);
}

function date(value: unknown, label: string): string | undefined {
  if (value === undefined || value === '') return undefined;
  if (typeof value !== 'string' || !DATE.test(value) || Number.isNaN(Date.parse(value))) {
    throw invalidInput(`${label} phải có dạng YYYY-MM-DD`);
  }
  return value;
}

export function parseOrderQuery(query: Record<string, unknown>): OrderQuery {
  const districts = list(query.district);
  if (!districts.every(isDistrict)) throw invalidInput('Quận/huyện không hợp lệ');
  const status = query.status;
  if (status !== undefined && !['NEW', 'ASSIGNED', 'CONTACTED', 'ON_THE_WAY', 'ARRIVED', 'COMPLETED', 'CANCELLED'].includes(status as string)) {
    throw invalidInput('Trạng thái không hợp lệ');
  }
  const returned = query.returned;
  if (returned !== undefined && returned !== 'true' && returned !== 'false')
    throw invalidInput('Bộ lọc trả về không hợp lệ');
  const late = query.late;
  if (late !== undefined && late !== '1' && late !== 'true') throw invalidInput('Bộ lọc trễ không hợp lệ');
  const reconciled = query.reconciled;
  if (reconciled !== undefined && reconciled !== 'true' && reconciled !== 'false')
    throw invalidInput('Bộ lọc đối soát không hợp lệ');
  const assignee = query.assignee;
  if (assignee !== undefined && (typeof assignee !== 'string' || (assignee !== 'none' && !UUID.test(assignee)))) {
    throw invalidInput('Nhân viên không hợp lệ');
  }
  const sort = query.sort ?? 'date';
  if (sort !== 'date' && sort !== 'district' && sort !== 'price') throw invalidInput('Cách sắp xếp không hợp lệ');
  const order = query.order ?? 'asc';
  if (order !== 'asc' && order !== 'desc') throw invalidInput('Chiều sắp xếp không hợp lệ');
  const q = typeof query.q === 'string' && query.q.trim() ? query.q.trim() : undefined;
  return {
    districts: districts as District[],
    from: date(query.from, 'Từ ngày'),
    to: date(query.to, 'Đến ngày'),
    status: status as order_status | undefined,
    assignee: assignee as string | undefined,
    returned: returned === undefined ? undefined : returned === 'true',
    late: late === undefined ? undefined : true,
    reconciled: reconciled === undefined ? undefined : reconciled === 'true',
    q,
    sort,
    order,
  };
}
