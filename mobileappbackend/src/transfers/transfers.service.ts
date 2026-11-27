import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { InjectDataSource, InjectRepository } from '@nestjs/typeorm';
import { DataSource, QueryFailedError, Repository } from 'typeorm';
import {
  Transfer,
  TransferStatus,
} from './entities/transfer.entity.js';
import type { CreateTransferDto } from './dto/create-transfer.dto.js';
import { hashTransferRequest } from '../common/utils/crypto.util.js';
import { NotificationsService } from '../notifications/notifications.service.js';
import { WalletService } from '../wallet/wallet.service.js';
import { User } from '../users/entities/user.entity.js';

@Injectable()
export class TransfersService {
  constructor(
    @InjectRepository(Transfer)
    private readonly transfers: Repository<Transfer>,
    @InjectDataSource()
    private readonly dataSource: DataSource,
    private readonly notificationsService: NotificationsService,
    private readonly walletService: WalletService,
  ) {}

  async create(senderId: string, dto: CreateTransferDto, idempotencyKey: string) {
    if (!idempotencyKey?.trim()) {
      throw new BadRequestException('Idempotency-Key header is required');
    }
    if (dto.amount <= 0) {
      throw new BadRequestException('Amount must be positive');
    }

    const requestHash = hashTransferRequest(dto);

    try {
      const saved = await this.dataSource.transaction(async (manager) => {
        const repo = manager.getRepository(Transfer);
        const transfer = repo.create({
          senderId,
          recipientPhone: dto.recipientPhone,
          amount: dto.amount,
          currency: dto.currency.toUpperCase(),
          description: dto.description ?? null,
          status: TransferStatus.PENDING,
          idempotencyKey,
          requestHash,
        });
        const created = await repo.save(transfer);
        // Reserve funds immediately on creation.
        await this.walletService.debitForTransfer(
          manager,
          senderId,
          dto.amount,
          created.id,
        );
        return created;
      });

      await this.notificationsService.notifyTransferStatus(saved);
      return this.toResponse(saved);
    } catch (error) {
      if (!this.isUniqueViolation(error)) {
        throw error;
      }

      const existing = await this.transfers.findOne({
        where: { senderId, idempotencyKey },
      });
      if (!existing) {
        throw error;
      }
      if (existing.requestHash !== requestHash) {
        throw new ConflictException(
          'Idempotency-Key already used with a different payload',
        );
      }
      return this.toResponse(existing);
    }
  }

  async list(senderId: string) {
    const items = await this.transfers.find({
      where: { senderId },
      order: { createdAt: 'DESC' },
      take: 100,
    });
    return items.map((t) => this.toResponse(t));
  }

  async getOne(id: string, senderId: string) {
    const transfer = await this.findOwned(id, senderId);
    return this.toResponse(transfer);
  }

  async getStatus(id: string, senderId: string) {
    const transfer = await this.findOwned(id, senderId);
    return {
      id: transfer.id,
      status: transfer.status,
      updatedAt: transfer.updatedAt.toISOString(),
    };
  }

  async cancel(id: string, senderId: string) {
    const updated = await this.applyStatusChange(
      id,
      TransferStatus.CANCELLED,
      senderId,
    );
    await this.notificationsService.notifyTransferStatus(updated);
    return this.toResponse(updated);
  }

  async syncPending(
    senderId: string,
    items: Array<{
      idempotencyKey: string;
      recipientPhone: string;
      amount: number;
      currency: string;
      description?: string;
    }>,
  ) {
    const results = [];
    for (const item of items) {
      results.push(await this.create(senderId, item, item.idempotencyKey));
    }
    return { items: results };
  }

  async updateStatus(id: string, status: TransferStatus): Promise<Transfer> {
    const updated = await this.applyStatusChange(id, status);
    await this.notificationsService.notifyTransferStatus(updated);

    // Notify recipient too when money lands.
    if (status === TransferStatus.COMPLETED) {
      const recipient = await this.dataSource
        .getRepository(User)
        .findOne({ where: { phoneNumber: updated.recipientPhone } });
      if (recipient) {
        await this.notificationsService.notifyTransferStatus(
          updated,
          recipient.id,
        );
      }
    }

    return updated;
  }

  async changesSince(senderId: string, since: Date) {
    const items = await this.transfers
      .createQueryBuilder('t')
      .where('t.sender_id = :senderId', { senderId })
      .andWhere('t.updated_at > :since', { since })
      .orderBy('t.updated_at', 'ASC')
      .getMany();
    return items.map((t) => this.toResponse(t));
  }

  toResponse(transfer: Transfer) {
    return {
      id: transfer.id,
      status: transfer.status,
      amount: transfer.amount,
      currency: transfer.currency,
      recipientPhone: transfer.recipientPhone,
      description: transfer.description,
      idempotencyKey: transfer.idempotencyKey,
      createdAt: transfer.createdAt.toISOString(),
      updatedAt: transfer.updatedAt.toISOString(),
      completedAt: transfer.completedAt?.toISOString() ?? null,
    };
  }

  private async applyStatusChange(
    id: string,
    next: TransferStatus,
    requiredSenderId?: string,
  ): Promise<Transfer> {
    return this.dataSource.transaction(async (manager) => {
      const repo = manager.getRepository(Transfer);
      const transfer = await repo.findOne({
        where: requiredSenderId
          ? { id, senderId: requiredSenderId }
          : { id },
        lock: { mode: 'pessimistic_write' },
      });
      if (!transfer) {
        throw new NotFoundException('Transfer not found');
      }

      const previous = transfer.status;
      if (previous === next) {
        return transfer;
      }

      if (
        previous === TransferStatus.COMPLETED ||
        previous === TransferStatus.CANCELLED ||
        previous === TransferStatus.FAILED
      ) {
        throw new ConflictException(
          `Cannot move transfer from terminal status ${previous}`,
        );
      }

      const completedAt =
        next === TransferStatus.COMPLETED ||
        next === TransferStatus.FAILED ||
        next === TransferStatus.CANCELLED
          ? new Date()
          : null;

      await repo.update({ id }, { status: next, completedAt });

      // Refund sender when transfer dies after funds were reserved at PENDING.
      if (
        (next === TransferStatus.CANCELLED || next === TransferStatus.FAILED) &&
        (previous === TransferStatus.PENDING ||
          previous === TransferStatus.PROCESSING)
      ) {
        await this.walletService.refundTransfer(
          manager,
          transfer.senderId,
          transfer.amount,
          transfer.id,
        );
      }

      // Credit recipient when transfer completes.
      if (next === TransferStatus.COMPLETED) {
        const recipient = await manager.getRepository(User).findOne({
          where: { phoneNumber: transfer.recipientPhone },
        });
        if (recipient) {
          await this.walletService.creditForTransfer(
            manager,
            recipient.id,
            transfer.amount,
            transfer.id,
          );
        }
      }

      return repo.findOneByOrFail({ id });
    });
  }

  private async findOwned(id: string, senderId: string) {
    const transfer = await this.transfers.findOne({ where: { id, senderId } });
    if (!transfer) {
      throw new NotFoundException('Transfer not found');
    }
    return transfer;
  }

  private isUniqueViolation(error: unknown): boolean {
    return (
      error instanceof QueryFailedError &&
      (error as QueryFailedError & { driverError?: { code?: string } })
        .driverError?.code === '23505'
    );
  }
}
