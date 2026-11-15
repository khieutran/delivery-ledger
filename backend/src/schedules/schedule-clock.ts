import { Inject, Injectable } from "@nestjs/common";
import { APP_CONFIG, type AppConfig } from "../config/env.validation";

/** "Bây giờ" của phần lịch làm việc; e2e đặt giờ cố định qua SCHEDULE_FAKE_NOW (specs/014 research R12). */
@Injectable()
export class ScheduleClock {
  constructor(@Inject(APP_CONFIG) private readonly config: AppConfig) {}

  now(): Date {
    return this.config.scheduleFakeNow
      ? new Date(this.config.scheduleFakeNow.getTime())
      : new Date();
  }
}
