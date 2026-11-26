import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { Transfer } from './entities/transfer.entity.js';
import { TransfersService } from './transfers.service.js';
import { TransfersController } from './transfers.controller.js';
import { NotificationsModule } from '../notifications/notifications.module.js';

@Module({
  imports: [TypeOrmModule.forFeature([Transfer]), NotificationsModule],
  controllers: [TransfersController],
  providers: [TransfersService],
  exports: [TransfersService, TypeOrmModule],
})
export class TransfersModule {}
