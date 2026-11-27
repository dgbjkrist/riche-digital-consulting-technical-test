import { Module } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { TypeOrmModule } from '@nestjs/typeorm';
import { APP_GUARD, APP_INTERCEPTOR } from '@nestjs/core';
import { ThrottlerGuard, ThrottlerModule } from '@nestjs/throttler';
import configuration from './config/configuration.js';
import { validateEnv } from './config/env.validation.js';
import { UsersModule } from './users/users.module.js';
import { AuthModule } from './auth/auth.module.js';
import { SessionsModule } from './sessions/sessions.module.js';
import { DevicesModule } from './devices/devices.module.js';
import { TransfersModule } from './transfers/transfers.module.js';
import { NotificationsModule } from './notifications/notifications.module.js';
import { SynchronizationModule } from './synchronization/synchronization.module.js';
import { SimulationModule } from './simulation/simulation.module.js';
import { HealthModule } from './health/health.module.js';
import { WalletModule } from './wallet/wallet.module.js';
import { JwtAuthGuard } from './common/guards/jwt-auth.guard.js';
import { SimulationInterceptor } from './common/interceptors/simulation.interceptor.js';

@Module({
  imports: [
    ConfigModule.forRoot({
      isGlobal: true,
      load: [configuration],
      validate: validateEnv,
    }),
    ThrottlerModule.forRootAsync({
      inject: [ConfigService],
      useFactory: (config: ConfigService) => [
        {
          ttl: config.get<number>('throttle.ttlMs') ?? 60_000,
          limit: config.get<number>('throttle.limit') ?? 100,
        },
      ],
    }),
    TypeOrmModule.forRootAsync({
      inject: [ConfigService],
      useFactory: (config: ConfigService) => ({
        type: 'postgres' as const,
        url: config.getOrThrow<string>('databaseUrl'),
        autoLoadEntities: true,
        synchronize: config.get<boolean>('dbSync') ?? true,
        ssl: { rejectUnauthorized: false },
        extra: {
          ssl: { rejectUnauthorized: false },
        },
        logging: ['error', 'warn'],
      }),
    }),
    WalletModule,
    UsersModule,
    AuthModule,
    SessionsModule,
    DevicesModule,
    TransfersModule,
    NotificationsModule,
    SynchronizationModule,
    SimulationModule,
    HealthModule,
  ],
  providers: [
    { provide: APP_GUARD, useClass: ThrottlerGuard },
    { provide: APP_GUARD, useClass: JwtAuthGuard },
    { provide: APP_INTERCEPTOR, useClass: SimulationInterceptor },
  ],
})
export class AppModule {}
