import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { Notification } from './entities/notification.entity.js';
import { FcmToken } from './entities/fcm-token.entity.js';
import { NotificationsService } from './notifications.service.js';
import { NotificationsController } from './notifications.controller.js';
import { FcmPushService } from './fcm-push.service.js';
import { WalletModule } from '../wallet/wallet.module.js';

@Module({
  imports: [
    TypeOrmModule.forFeature([Notification, FcmToken]),
    WalletModule,
  ],
  controllers: [NotificationsController],
  providers: [NotificationsService, FcmPushService],
  exports: [NotificationsService, FcmPushService],
})
export class NotificationsModule {}
