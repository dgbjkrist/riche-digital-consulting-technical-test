import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { JwtModule } from '@nestjs/jwt';
import { OtpCode } from './entities/otp-code.entity.js';
import { AuthService } from './auth.service.js';
import { AuthController } from './auth.controller.js';
import { UsersModule } from '../users/users.module.js';
import { SessionsModule } from '../sessions/sessions.module.js';
import { DevicesModule } from '../devices/devices.module.js';

@Module({
  imports: [
    TypeOrmModule.forFeature([OtpCode]),
    JwtModule.register({}),
    UsersModule,
    SessionsModule,
    DevicesModule,
  ],
  controllers: [AuthController],
  providers: [AuthService],
  exports: [AuthService, JwtModule],
})
export class AuthModule {}
