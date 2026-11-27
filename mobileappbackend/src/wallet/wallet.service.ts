import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { InjectDataSource, InjectRepository } from '@nestjs/typeorm';
import { DataSource, EntityManager, Repository } from 'typeorm';
import { User } from '../users/entities/user.entity.js';
import {
  WalletLedger,
  WalletLedgerType,
} from './entities/wallet-ledger.entity.js';

export const WELCOME_BONUS_AMOUNT = 20_000;

@Injectable()
export class WalletService {
  constructor(
    @InjectRepository(User)
    private readonly users: Repository<User>,
    @InjectRepository(WalletLedger)
    private readonly ledger: Repository<WalletLedger>,
    @InjectDataSource()
    private readonly dataSource: DataSource,
  ) {}

  async getBalance(userId: string): Promise<number> {
    const user = await this.users.findOne({ where: { id: userId } });
    if (!user) throw new NotFoundException('User not found');
    return user.balance;
  }

  /**
   * Credits the welcome bonus once. Safe to call multiple times.
   * Returns true when the bonus was newly granted.
   */
  async grantWelcomeBonusIfNeeded(userId: string): Promise<boolean> {
    return this.dataSource.transaction(async (manager) => {
      const user = await manager.getRepository(User).findOne({
        where: { id: userId },
        lock: { mode: 'pessimistic_write' },
      });
      if (!user) throw new NotFoundException('User not found');
      if (user.welcomeBonusGranted) return false;

      const balanceAfter = user.balance + WELCOME_BONUS_AMOUNT;
      await manager.getRepository(User).update(
        { id: userId },
        {
          balance: balanceAfter,
          welcomeBonusGranted: true,
        },
      );
      await manager.getRepository(WalletLedger).save(
        manager.getRepository(WalletLedger).create({
          userId,
          type: WalletLedgerType.WELCOME_BONUS,
          amount: WELCOME_BONUS_AMOUNT,
          balanceAfter,
          transferId: null,
          description: 'Bonus de bienvenue',
        }),
      );
      return true;
    });
  }

  async debitForTransfer(
    manager: EntityManager,
    userId: string,
    amount: number,
    transferId: string,
  ): Promise<number> {
    if (amount <= 0) {
      throw new BadRequestException('Amount must be positive');
    }
    const user = await manager.getRepository(User).findOne({
      where: { id: userId },
      lock: { mode: 'pessimistic_write' },
    });
    if (!user) throw new NotFoundException('User not found');
    if (user.balance < amount) {
      throw new BadRequestException(
        `Solde insuffisant (${user.balance} XOF disponible, ${amount} XOF requis)`,
      );
    }
    const balanceAfter = user.balance - amount;
    await manager.getRepository(User).update({ id: userId }, { balance: balanceAfter });
    await manager.getRepository(WalletLedger).save(
      manager.getRepository(WalletLedger).create({
        userId,
        type: WalletLedgerType.TRANSFER_DEBIT,
        amount: -amount,
        balanceAfter,
        transferId,
        description: 'Débit transfert',
      }),
    );
    return balanceAfter;
  }

  async creditForTransfer(
    manager: EntityManager,
    userId: string,
    amount: number,
    transferId: string,
  ): Promise<number> {
    if (amount <= 0) {
      throw new BadRequestException('Amount must be positive');
    }
    const user = await manager.getRepository(User).findOne({
      where: { id: userId },
      lock: { mode: 'pessimistic_write' },
    });
    if (!user) throw new NotFoundException('User not found');
    const balanceAfter = user.balance + amount;
    await manager.getRepository(User).update({ id: userId }, { balance: balanceAfter });
    await manager.getRepository(WalletLedger).save(
      manager.getRepository(WalletLedger).create({
        userId,
        type: WalletLedgerType.TRANSFER_CREDIT,
        amount,
        balanceAfter,
        transferId,
        description: 'Crédit transfert reçu',
      }),
    );
    return balanceAfter;
  }

  async refundTransfer(
    manager: EntityManager,
    userId: string,
    amount: number,
    transferId: string,
  ): Promise<number> {
    if (amount <= 0) {
      throw new BadRequestException('Amount must be positive');
    }
    const user = await manager.getRepository(User).findOne({
      where: { id: userId },
      lock: { mode: 'pessimistic_write' },
    });
    if (!user) throw new NotFoundException('User not found');
    const balanceAfter = user.balance + amount;
    await manager.getRepository(User).update({ id: userId }, { balance: balanceAfter });
    await manager.getRepository(WalletLedger).save(
      manager.getRepository(WalletLedger).create({
        userId,
        type: WalletLedgerType.TRANSFER_REFUND,
        amount,
        balanceAfter,
        transferId,
        description: 'Remboursement transfert annulé/échoué',
      }),
    );
    return balanceAfter;
  }

  async markWelcomePushSent(userId: string) {
    await this.users.update({ id: userId }, { welcomePushSent: true });
  }

  async needsWelcomePush(userId: string): Promise<boolean> {
    const user = await this.users.findOne({ where: { id: userId } });
    return !!user && user.welcomeBonusGranted && !user.welcomePushSent;
  }
}
