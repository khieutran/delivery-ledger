import { Injectable, ServiceUnavailableException } from '@nestjs/common';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { PrismaService } from '../prisma/prisma.service';

export interface HealthBody {
  status: 'ok' | 'error';
  version: string;
  database: 'up' | 'down';
}

const version = (JSON.parse(readFileSync(join(__dirname, '../../package.json'), 'utf8')) as {
  version: string;
}).version;

@Injectable()
export class HealthService {
  constructor(private readonly prisma: PrismaService) {}

  async check(): Promise<HealthBody> {
    try {
      await this.prisma.$queryRaw`SELECT 1`;
      return { status: 'ok', version, database: 'up' };
    } catch {
      throw new ServiceUnavailableException({ status: 'error', version, database: 'down' });
    }
  }
}
