import {
  Body,
  Controller,
  Get,
  HttpCode,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  UseGuards,
} from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import { SimulationService } from './simulation.service.js';
import { ActivateScenarioDto } from './dto/activate-scenario.dto.js';
import { UpdateTransferStatusDto } from './dto/update-transfer-status.dto.js';
import { DevOnlyGuard } from '../common/guards/dev-only.guard.js';
import { Public } from '../common/decorators/public.decorator.js';

@ApiTags('dev-simulation')
@Public()
@UseGuards(DevOnlyGuard)
@Controller('dev')
export class SimulationController {
  constructor(private readonly simulationService: SimulationService) {}

  @Get('simulation/scenarios')
  listScenarios() {
    return this.simulationService.listScenarios();
  }

  @Post('simulation/activate')
  @HttpCode(200)
  activate(@Body() dto: ActivateScenarioDto) {
    return this.simulationService.activate(dto.scenario);
  }

  @Post('simulation/reset')
  @HttpCode(200)
  reset() {
    return this.simulationService.reset();
  }

  @Patch('transfers/:id/status')
  updateTransferStatus(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateTransferStatusDto,
  ) {
    return this.simulationService.updateTransferStatus(id, dto.status);
  }

  @Get('simulation/logs')
  logs() {
    return this.simulationService.getLogs();
  }
}
