import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { Transfer } from './entities/transfer.entity.js';
import { TransfersService } from './transfers.service.js';
import { TransfersController } from './transfers.controller.js';
import { NotificationsModule } from '../notifications/notifications.module.js';
import { WalletModule } from '../wallet/wallet.module.js';

@Module({
  imports: [
    TypeOrmModule.forFeature([Transfer]),
    NotificationsModule,
    WalletModule,
  ],
  controllers: [TransfersController],
  providers: [TransfersService],
  exports: [TransfersService, TypeOrmModule],
})
export class TransfersModule {}
