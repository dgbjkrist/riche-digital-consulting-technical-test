import { Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { User } from './entities/user.entity.js';
import { WalletService } from '../wallet/wallet.service.js';
import { NotificationsService } from '../notifications/notifications.service.js';

export type CreatedUserResult = {
  user: User;
  created: boolean;
  bonusGranted: boolean;
};

@Injectable()
export class UsersService {
  constructor(
    @InjectRepository(User)
    private readonly users: Repository<User>,
    private readonly walletService: WalletService,
    private readonly notificationsService: NotificationsService,
  ) {}

  findById(id: string) {
    return this.users.findOne({ where: { id } });
  }

  findByPhone(phoneNumber: string) {
    return this.users.findOne({ where: { phoneNumber } });
  }

  async findOrCreateByPhone(phoneNumber: string): Promise<CreatedUserResult> {
    const existing = await this.findByPhone(phoneNumber);
    if (existing) {
      return { user: existing, created: false, bonusGranted: false };
    }

    const user = await this.users.save(
      this.users.create({
        phoneNumber,
        balance: 0,
        welcomeBonusGranted: false,
        welcomePushSent: false,
      }),
    );

    const bonusGranted = await this.walletService.grantWelcomeBonusIfNeeded(
      user.id,
    );
    if (bonusGranted) {
      await this.notificationsService.recordWelcomeBonus(user.id);
    }

    const refreshed = (await this.findById(user.id))!;
    return { user: refreshed, created: true, bonusGranted };
  }
}
