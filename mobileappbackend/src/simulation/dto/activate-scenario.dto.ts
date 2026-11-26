import { ApiProperty } from '@nestjs/swagger';
import { IsEnum } from 'class-validator';
import { SimulationScenario } from '../entities/simulation-state.entity.js';

export class ActivateScenarioDto {
  @ApiProperty({ enum: SimulationScenario })
  @IsEnum(SimulationScenario)
  scenario!: SimulationScenario;
}
