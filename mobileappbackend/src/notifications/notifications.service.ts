import { Injectable, Logger, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Notification } from './entities/notification.entity.js';
import { FcmToken } from './entities/fcm-token.entity.js';
import type { RegisterFcmDto } from './dto/register-fcm.dto.js';
import type { Transfer } from '../transfers/entities/transfer.entity.js';
import { FcmPushService } from './fcm-push.service.js';
import { WalletService, WELCOME_BONUS_AMOUNT } from '../wallet/wallet.service.js';

@Injectable()
export class NotificationsService {
  private readonly logger = new Logger(NotificationsService.name);

  constructor(
    @InjectRepository(Notification)
    private readonly notifications: Repository<Notification>,
    @InjectRepository(FcmToken)
    private readonly fcmTokens: Repository<FcmToken>,
    private readonly fcmPush: FcmPushService,
    private readonly walletService: WalletService,
  ) {}

  async registerDevice(userId: string, dto: RegisterFcmDto) {
    const existing = await this.fcmTokens.findOne({
      where: { userId, token: dto.token },
    });
    let device: FcmToken;
    if (existing) {
      await this.fcmTokens.update(
        { id: existing.id },
        {
          deviceId: dto.deviceId ?? existing.deviceId,
          platform: dto.platform ?? existing.platform,
        },
      );
      device = await this.fcmTokens.findOneByOrFail({ id: existing.id });
    } else {
      device = await this.fcmTokens.save(
        this.fcmTokens.create({
          userId,
          token: dto.token,
          deviceId: dto.deviceId ?? null,
          platform: dto.platform ?? null,
        }),
      );
    }

    // After the first real FCM token, deliver the welcome bonus push if pending.
    await this.sendWelcomeBonusIfNeeded(userId);
    return device;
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

  async notifyTransferStatus(transfer: Transfer, userId?: string) {
    const targetUserId = userId ?? transfer.senderId;
    const title = 'Mise à jour du transfert';
    const body = `Votre transfert de ${transfer.amount} ${transfer.currency} est maintenant ${transfer.status}`;
    const notification = await this.notifications.save(
      this.notifications.create({
        userId: targetUserId,
        title,
        body,
        transferId: transfer.id,
        data: {
          type: 'TRANSFER_STATUS_CHANGED',
          transferId: transfer.id,
          status: transfer.status,
        },
        readAt: null,
      }),
    );

    await this.pushToUser(targetUserId, {
      title,
      body,
      data: {
        type: 'TRANSFER_STATUS_CHANGED',
        transferId: transfer.id,
        status: transfer.status,
      },
    });

    return notification;
  }

  async recordWelcomeBonus(userId: string) {
    const title = 'Bienvenue sur FinPay 🎉';
    const body = `Vous avez reçu un bonus de ${WELCOME_BONUS_AMOUNT.toLocaleString('fr-FR')} XOF. Bonne utilisation !`;
    await this.notifications.save(
      this.notifications.create({
        userId,
        title,
        body,
        transferId: null,
        data: {
          type: 'WELCOME_BONUS',
          amount: String(WELCOME_BONUS_AMOUNT),
          currency: 'XOF',
        },
        readAt: null,
      }),
    );
  }

  async sendWelcomeBonusIfNeeded(userId: string) {
    const needed = await this.walletService.needsWelcomePush(userId);
    if (!needed) return;

    const title = 'Bienvenue sur FinPay 🎉';
    const body = `Félicitations ! Un bonus de ${WELCOME_BONUS_AMOUNT.toLocaleString('fr-FR')} XOF a été crédité sur votre compte.`;
    const sent = await this.pushToUser(userId, {
      title,
      body,
      data: {
        type: 'WELCOME_BONUS',
        amount: String(WELCOME_BONUS_AMOUNT),
        currency: 'XOF',
      },
    });
    if (sent) {
      await this.walletService.markWelcomePushSent(userId);
    }
  }

  private async pushToUser(
    userId: string,
    message: { title: string; body: string; data: Record<string, string> },
  ): Promise<boolean> {
    const tokens = await this.fcmTokens.find({ where: { userId } });
    if (!tokens.length) {
      this.logger.warn(`No FCM token for user ${userId}`);
      return false;
    }
    let any = false;
    for (const row of tokens) {
      const ok = await this.fcmPush.send({
        token: row.token,
        title: message.title,
        body: message.body,
        data: message.data,
      });
      any = any || ok;
    }
    return any;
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
