import { Controller, Get } from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import {
  HealthCheck,
  HealthCheckService,
  TypeOrmHealthIndicator,
} from '@nestjs/terminus';
import { Public } from '../common/decorators/public.decorator.js';

@ApiTags('health')
@Public()
@Controller('health')
export class HealthController {
  constructor(
    private readonly health: HealthCheckService,
    private readonly db: TypeOrmHealthIndicator,
  ) {}

  @Get()
  liveness() {
    return {
      status: 'ok',
      service: 'finpay-api',
      timestamp: new Date().toISOString(),
    };
  }

  @Get('database')
  @HealthCheck()
  database() {
    return this.health.check([() => this.db.pingCheck('database')]);
  }
}
