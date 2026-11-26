import { Module } from '@nestjs/common';
import { SynchronizationService } from './synchronization.service.js';
import { SynchronizationController } from './synchronization.controller.js';
import { TransfersModule } from '../transfers/transfers.module.js';

@Module({
  imports: [TransfersModule],
  controllers: [SynchronizationController],
  providers: [SynchronizationService],
})
export class SynchronizationModule {}
