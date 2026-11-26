import { Injectable, Logger, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Notification } from './entities/notification.entity.js';
import { FcmToken } from './entities/fcm-token.entity.js';
import type { RegisterFcmDto } from './dto/register-fcm.dto.js';
import type { Transfer } from '../transfers/entities/transfer.entity.js';

@Injectable()
export class NotificationsService {
  private readonly logger = new Logger(NotificationsService.name);

  constructor(
    @InjectRepository(Notification)
    private readonly notifications: Repository<Notification>,
    @InjectRepository(FcmToken)
    private readonly fcmTokens: Repository<FcmToken>,
  ) {}

  async registerDevice(userId: string, dto: RegisterFcmDto) {
    const existing = await this.fcmTokens.findOne({
      where: { userId, token: dto.token },
    });
    if (existing) {
      await this.fcmTokens.update(
        { id: existing.id },
        {
          deviceId: dto.deviceId ?? existing.deviceId,
          platform: dto.platform ?? existing.platform,
        },
      );
      return this.fcmTokens.findOneByOrFail({ id: existing.id });
    }
    return this.fcmTokens.save(
      this.fcmTokens.create({
        userId,
        token: dto.token,
        deviceId: dto.deviceId ?? null,
        platform: dto.platform ?? null,
      }),
    );
  }

  async unregisterDevice(id: string, userId: string) {
    const result = await this.fcmTokens.delete({ id, userId });
    if (!result.affected) {
      throw new NotFoundException('FCM device not found');
    }
    return { message: 'FCM token removed' };
  }

  async list(userId: string) {
    const items = await this.notifications.find({
      where: { userId },
      order: { createdAt: 'DESC' },
      take: 100,
    });
    return items.map((n) => this.toResponse(n));
  }

  async markRead(id: string, userId: string) {
    const result = await this.notifications.update(
      { id, userId },
      { readAt: new Date() },
    );
    if (!result.affected) {
      throw new NotFoundException('Notification not found');
    }
    const notification = await this.notifications.findOneByOrFail({ id });
    return this.toResponse(notification);
  }

  async notifyTransferStatus(transfer: Transfer) {
    const title = 'Mise à jour du transfert';
    const body = `Votre transfert de ${transfer.amount} ${transfer.currency} est maintenant ${transfer.status}`;
    const notification = await this.notifications.save(
      this.notifications.create({
        userId: transfer.senderId,
        title,
        body,
        transferId: transfer.id,
        data: {
          transferId: transfer.id,
          status: transfer.status,
        },
        readAt: null,
      }),
    );

    const tokens = await this.fcmTokens.find({
      where: { userId: transfer.senderId },
    });
    for (const token of tokens) {
      // Real FCM push would go here. For the technical test we log the payload.
      this.logger.log(
        `FCM push → ${token.token.slice(0, 12)}… | ${title} | ${body}`,
      );
    }

    return notification;
  }

  toResponse(notification: Notification) {
    return {
      id: notification.id,
      title: notification.title,
      body: notification.body,
      transferId: notification.transferId,
      data: notification.data,
      readAt: notification.readAt?.toISOString() ?? null,
      createdAt: notification.createdAt.toISOString(),
    };
  }
}
