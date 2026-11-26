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
    const env = this.configService.get<string>('nodeEnv') ?? 'development';
    if (env === 'production') {
      throw new ForbiddenException('Simulation endpoints are disabled in production');
    }
    return true;
  }
}
