import { Controller, Get } from '@nestjs/common';
import { Public } from '../auth/decorators';
import { HealthService, type HealthBody } from './health.service';

@Controller('health')
export class HealthController {
  constructor(private readonly health: HealthService) {}

  @Public()
  @Get()
  check(): Promise<HealthBody> {
    return this.health.check();
  }
}
