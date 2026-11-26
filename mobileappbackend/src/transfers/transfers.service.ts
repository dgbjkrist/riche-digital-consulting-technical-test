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

@Injectable()
export class TransfersService {
  constructor(
    @InjectRepository(Transfer)
    private readonly transfers: Repository<Transfer>,
    @InjectDataSource()
    private readonly dataSource: DataSource,
    private readonly notificationsService: NotificationsService,
  ) {}

  async create(senderId: string, dto: CreateTransferDto, idempotencyKey: string) {
    if (!idempotencyKey?.trim()) {
      throw new BadRequestException('Idempotency-Key header is required');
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
        return repo.save(transfer);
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
    const transfer = await this.findOwned(id, senderId);
    if (
      transfer.status === TransferStatus.COMPLETED ||
      transfer.status === TransferStatus.CANCELLED ||
      transfer.status === TransferStatus.FAILED
    ) {
      throw new ConflictException(
        `Cannot cancel a transfer in status ${transfer.status}`,
      );
    }

    await this.transfers.update(
      { id, senderId },
      { status: TransferStatus.CANCELLED },
    );
    const updated = await this.findOwned(id, senderId);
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
      results.push(
        await this.create(senderId, item, item.idempotencyKey),
      );
    }
    return { items: results };
  }

  async updateStatus(
    id: string,
    status: TransferStatus,
  ): Promise<Transfer> {
    const transfer = await this.transfers.findOne({ where: { id } });
    if (!transfer) {
      throw new NotFoundException('Transfer not found');
    }
    const completedAt =
      status === TransferStatus.COMPLETED ||
      status === TransferStatus.FAILED ||
      status === TransferStatus.CANCELLED
        ? new Date()
        : null;
    await this.transfers.update({ id }, { status, completedAt });
    const updated = await this.transfers.findOneByOrFail({ id });
    await this.notificationsService.notifyTransferStatus(updated);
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
