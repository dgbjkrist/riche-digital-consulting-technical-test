import {
  CanActivate,
  ExecutionContext,
  ForbiddenException,
  Injectable,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';

@Injectable()
export class DevOnlyGuard implements CanActivate {
  constructor(private readonly configService: ConfigService) {}

  canActivate(_context: ExecutionContext): boolean {
    const enabled = this.configService.get<boolean>('simulationEnabled') ?? false;
    if (!enabled) {
      throw new ForbiddenException(
        'Simulation endpoints are disabled. Set SIMULATION_ENABLED=true on this environment.',
      );
    }
    return true;
  }
}
