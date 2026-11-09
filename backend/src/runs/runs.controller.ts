import { Body, Controller, Param, Patch, Req } from '@nestjs/common';
import type { AuthenticatedRequest } from '../auth/auth.guard';
import { Roles } from '../auth/decorators';
import { parseManagerKmEdit } from './dto/run.dto';
import { RunsService } from './runs.service';

/** Lượt chạy, phía quản lý. */
@Controller('runs')
export class RunsController {
  constructor(private readonly runs: RunsService) {}

  @Roles('ADMIN')
  @Patch(':id/km')
  editKm(@Req() request: AuthenticatedRequest, @Param('id') id: string, @Body() body: unknown) {
    const input = parseManagerKmEdit(body);
    return this.runs.editKmByManager(request.user!.id, id, input.editedMeters, input.reason);
  }
}
