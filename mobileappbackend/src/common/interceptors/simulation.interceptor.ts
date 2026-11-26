import {
  CallHandler,
  ExecutionContext,
  Injectable,
  NestInterceptor,
  ServiceUnavailableException,
  InternalServerErrorException,
} from '@nestjs/common';
import { Observable, from, throwError } from 'rxjs';
import { switchMap, delay } from 'rxjs/operators';
import type { Response } from 'express';
import { SimulationService } from '../../simulation/simulation.service.js';
import { SimulationScenario } from '../../simulation/entities/simulation-state.entity.js';

@Injectable()
export class SimulationInterceptor implements NestInterceptor {
  constructor(private readonly simulationService: SimulationService) {}

  intercept(context: ExecutionContext, next: CallHandler): Observable<unknown> {
    const request = context.switchToHttp().getRequest<{
      method: string;
      url: string;
      route?: { path?: string };
    }>();
    const response = context.switchToHttp().getResponse<Response>();
    const path = request.url ?? '';

    // Never simulate health or simulation control endpoints themselves.
    if (
      path.includes('/health') ||
      path.includes('/dev/simulation') ||
      path.includes('/docs')
    ) {
      return next.handle();
    }

    return from(this.simulationService.getActiveScenario()).pipe(
      switchMap((scenario) => {
        if (scenario === SimulationScenario.NORMAL) {
          return next.handle();
        }

        if (scenario === SimulationScenario.HTTP_500) {
          return throwError(
            () => new InternalServerErrorException('Simulated HTTP 500'),
          );
        }
        if (scenario === SimulationScenario.HTTP_503) {
          return throwError(
            () => new ServiceUnavailableException('Simulated HTTP 503'),
          );
        }
        if (scenario === SimulationScenario.NETWORK_CUT) {
          // Close the socket without a proper HTTP response.
          response.socket?.destroy();
          return new Observable(() => undefined);
        }
        if (scenario === SimulationScenario.TIMEOUT) {
          // Hang forever (client should timeout).
          return new Observable(() => undefined);
        }
        if (scenario === SimulationScenario.SLOW_30S) {
          return next.handle().pipe(delay(30_000));
        }
        if (
          scenario === SimulationScenario.ACCEPT_THEN_DISCONNECT &&
          request.method === 'POST' &&
          path.includes('/transfers') &&
          !path.includes('/cancel') &&
          !path.includes('/sync')
        ) {
          return next.handle().pipe(
            switchMap(async (body) => {
              await this.simulationService.log(
                scenario,
                'accept_then_disconnect',
                { path, body },
              );
              // Persist succeeded; drop the response so the mobile never sees it.
              response.socket?.destroy();
              return undefined as never;
            }),
          );
        }

        return next.handle();
      }),
    );
  }
}
