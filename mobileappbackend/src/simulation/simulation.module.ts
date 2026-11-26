import { Module, forwardRef } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { SimulationState } from './entities/simulation-state.entity.js';
import { SimulationLog } from './entities/simulation-log.entity.js';
import { SimulationService } from './simulation.service.js';
import { SimulationController } from './simulation.controller.js';
import { TransfersModule } from '../transfers/transfers.module.js';

@Module({
  imports: [
    TypeOrmModule.forFeature([SimulationState, SimulationLog]),
    forwardRef(() => TransfersModule),
  ],
  controllers: [SimulationController],
  providers: [SimulationService],
  exports: [SimulationService],
})
export class SimulationModule {}
