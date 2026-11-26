import {
  CanActivate,
  ExecutionContext,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { JwtService } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { IS_PUBLIC_KEY } from '../decorators/public.decorator.js';
import type { AuthUser } from '../decorators/current-user.decorator.js';
import { Session } from '../../sessions/entities/session.entity.js';
import { SimulationService } from '../../simulation/simulation.service.js';
import { SimulationScenario } from '../../simulation/entities/simulation-state.entity.js';

type JwtPayload = {
  sub: string;
  phoneNumber: string;
  sessionId: string;
  deviceId?: string | null;
};

@Injectable()
export class JwtAuthGuard implements CanActivate {
  constructor(
    private readonly reflector: Reflector,
    private readonly jwtService: JwtService,
    private readonly configService: ConfigService,
    @InjectRepository(Session)
    private readonly sessions: Repository<Session>,
    private readonly simulationService: SimulationService,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const isPublic = this.reflector.getAllAndOverride<boolean>(IS_PUBLIC_KEY, [
      context.getHandler(),
      context.getClass(),
    ]);
    if (isPublic) {
      return true;
    }

    const request = context.switchToHttp().getRequest<{
      headers: { authorization?: string };
      user?: AuthUser;
    }>();
    const header = request.headers.authorization;
    if (!header?.startsWith('Bearer ')) {
      throw new UnauthorizedException('Missing bearer token');
    }

    const token = header.slice('Bearer '.length).trim();
    let payload: JwtPayload;
    try {
      payload = await this.jwtService.verifyAsync<JwtPayload>(token, {
        secret: this.configService.getOrThrow<string>('jwt.accessSecret'),
      });
    } catch {
      throw new UnauthorizedException('Invalid or expired access token');
    }

    const scenario = await this.simulationService.getActiveScenario();
    if (scenario === SimulationScenario.SESSION_EXPIRED) {
      throw new UnauthorizedException('Session expired (simulation)');
    }
    if (scenario === SimulationScenario.SESSION_REVOKED) {
      throw new UnauthorizedException('Session revoked (simulation)');
    }

    const session = await this.sessions.findOne({
      where: { id: payload.sessionId, userId: payload.sub },
    });
    if (!session || session.revokedAt) {
      throw new UnauthorizedException('Session revoked');
    }
    if (session.expiresAt.getTime() < Date.now()) {
      throw new UnauthorizedException('Session expired');
    }

    await this.sessions.update(
      { id: session.id },
      { lastSeenAt: new Date() },
    );

    request.user = {
      id: payload.sub,
      phoneNumber: payload.phoneNumber,
      sessionId: payload.sessionId,
      deviceId: payload.deviceId ?? session.deviceId,
    };
    return true;
  }
}
