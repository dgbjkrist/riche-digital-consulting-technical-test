import { BadRequestException, Injectable } from '@nestjs/common';
import { TransfersService } from '../transfers/transfers.service.js';
import type { CreateTransferDto } from '../transfers/dto/create-transfer.dto.js';

@Injectable()
export class SynchronizationService {
  constructor(private readonly transfersService: TransfersService) {}

  async getChanges(userId: string, sinceRaw?: string) {
    if (!sinceRaw) {
      throw new BadRequestException('Query param "since" (ISO date) is required');
    }
    const since = new Date(sinceRaw);
    if (Number.isNaN(since.getTime())) {
      throw new BadRequestException('Invalid "since" date');
    }
    const transfers = await this.transfersService.changesSince(userId, since);
    return {
      since: since.toISOString(),
      serverTime: new Date().toISOString(),
      transfers,
    };
  }

  pushTransfers(
    userId: string,
    transfers: Array<CreateTransferDto & { idempotencyKey: string }>,
  ) {
    // Reuses the same idempotent create path — never bypasses idempotency.
    return this.transfersService.syncPending(userId, transfers);
  }

  async status(userId: string) {
    const transfers = await this.transfersService.list(userId);
    const pending = transfers.filter((t) => t.status === 'PENDING').length;
    return {
      pendingTransfers: pending,
      totalTransfers: transfers.length,
      serverTime: new Date().toISOString(),
    };
  }
}
