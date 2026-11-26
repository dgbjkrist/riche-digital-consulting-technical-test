import { Body, Controller, Get, HttpCode, Post, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { SynchronizationService } from './synchronization.service.js';
import {
  CurrentUser,
  type AuthUser,
} from '../common/decorators/current-user.decorator.js';
import type { CreateTransferDto } from '../transfers/dto/create-transfer.dto.js';

@ApiTags('sync')
@ApiBearerAuth()
@Controller('sync')
export class SynchronizationController {
  constructor(private readonly synchronizationService: SynchronizationService) {}

  @Get('changes')
  getChanges(
    @CurrentUser() user: AuthUser,
    @Query('since') since?: string,
  ) {
    return this.synchronizationService.getChanges(user.id, since);
  }

  @Post('transfers')
  @HttpCode(200)
  pushTransfers(
    @CurrentUser() user: AuthUser,
    @Body()
    body: {
      transfers: Array<CreateTransferDto & { idempotencyKey: string }>;
    },
  ) {
    return this.synchronizationService.pushTransfers(
      user.id,
      body.transfers ?? [],
    );
  }

  @Get('status')
  status(@CurrentUser() user: AuthUser) {
    return this.synchronizationService.status(user.id);
  }
}
