import { Body, Controller, HttpCode, Param, Patch, Post, Req, Res } from '@nestjs/common';
import type { AuthenticatedRequest } from '../auth/auth.guard';
import { Roles } from '../auth/decorators';
import { parseArriveInput, parseKmEdit, parsePointsInput, parseStartInput } from './dto/run.dto';
import { RunsService } from './runs.service';

/** Lượt chạy đơn của nhân viên đang đăng nhập. */
@Controller('me/runs')
export class CourierRunsController {
  constructor(private readonly runs: RunsService) {}

  @Roles('COURIER')
  @Post()
  async start(
    @Req() request: AuthenticatedRequest,
    @Body() body: unknown,
    @Res({ passthrough: true }) response: { status(code: number): unknown },
  ) {
    const { created, run } = await this.runs.start(request.user!.id, parseStartInput(body));
    response.status(created ? 201 : 200);
    return run;
  }

  @Roles('COURIER')
  @HttpCode(204)
  @Post(':id/points')
  async points(@Req() request: AuthenticatedRequest, @Param('id') id: string, @Body() body: unknown) {
    await this.runs.addPoints(request.user!.id, id, parsePointsInput(body));
  }

  @Roles('COURIER')
  @HttpCode(200)
  @Post(':id/arrive')
  arrive(@Req() request: AuthenticatedRequest, @Param('id') id: string, @Body() body: unknown) {
    return this.runs.arrive(request.user!.id, id, parseArriveInput(body));
  }

  @Roles('COURIER')
  @HttpCode(200)
  @Post(':id/cancel')
  cancel(@Req() request: AuthenticatedRequest, @Param('id') id: string) {
    return this.runs.cancel(request.user!.id, id);
  }

  @Roles('COURIER')
  @Patch(':id/km')
  editKm(@Req() request: AuthenticatedRequest, @Param('id') id: string, @Body() body: unknown) {
    return this.runs.editKm(request.user!.id, id, parseKmEdit(body));
  }
}
