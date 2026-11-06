import { Controller, Get } from '@nestjs/common';
import { HealthService, type HealthBody } from './health.service';

@Controller('health')
export class HealthController {
  constructor(private readonly health: HealthService) {}

  @Get()
  check(): Promise<HealthBody> {
    return this.health.check();
  }
}
