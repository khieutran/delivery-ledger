import { Controller, Get, Query } from '@nestjs/common';
import { Roles } from '../auth/decorators';
import { invalidInput, UUID } from '../common/input';
import { DATE } from '../orders/dto/order-query.dto';
import { ShiftsService } from './shifts.service';

function optionalDate(value: unknown, label: string): string | undefined {
  if (value === undefined || value === '') return undefined;
  if (typeof value !== 'string' || !DATE.test(value) || Number.isNaN(Date.parse(value))) {
    throw invalidInput(`${label} phải có dạng YYYY-MM-DD`);
  }
  return value;
}

/** Ca đã chốt của các nhân viên, cho quản lý (specs/011 US4). */
@Controller('shifts')
export class ShiftsAdminController {
  constructor(private readonly shifts: ShiftsService) {}

  @Roles('ADMIN')
  @Get()
  list(@Query() query: Record<string, unknown>) {
    const courierId = query.courierId;
    if (courierId !== undefined && (typeof courierId !== 'string' || !UUID.test(courierId))) {
      throw invalidInput('Nhân viên không hợp lệ');
    }
    return this.shifts.forManager({
      courierId: courierId as string | undefined,
      from: optionalDate(query.from, 'Từ ngày'),
      to: optionalDate(query.to, 'Đến ngày'),
    });
  }
}
