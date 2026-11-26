import { Injectable, OnModuleInit } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import {
  SimulationScenario,
  SimulationState,
} from './entities/simulation-state.entity.js';
import { SimulationLog } from './entities/simulation-log.entity.js';
import { TransfersService } from '../transfers/transfers.service.js';
import { TransferStatus } from '../transfers/entities/transfer.entity.js';

const SCENARIO_DESCRIPTIONS: Record<SimulationScenario, string> = {
  [SimulationScenario.NORMAL]: 'Réponses normales',
  [SimulationScenario.SLOW_30S]: 'Latence artificielle de 30 secondes',
  [SimulationScenario.TIMEOUT]: 'La requête ne répond jamais',
  [SimulationScenario.ACCEPT_THEN_DISCONNECT]:
    'Le transfert est persisté puis la connexion est coupée avant la réponse',
  [SimulationScenario.NETWORK_CUT]: 'Coupure réseau immédiate',
  [SimulationScenario.HTTP_500]: 'Répond toujours HTTP 500',
  [SimulationScenario.HTTP_503]: 'Répond toujours HTTP 503',
  [SimulationScenario.SESSION_EXPIRED]: 'Les tokens access sont rejetés comme expirés',
  [SimulationScenario.SESSION_REVOKED]: 'Les sessions sont rejetées comme révoquées',
};

@Injectable()
export class SimulationService implements OnModuleInit {
  private cachedScenario: SimulationScenario = SimulationScenario.NORMAL;

  constructor(
    @InjectRepository(SimulationState)
    private readonly states: Repository<SimulationState>,
    @InjectRepository(SimulationLog)
    private readonly logs: Repository<SimulationLog>,
    private readonly transfersService: TransfersService,
  ) {}

  async onModuleInit() {
    let state = await this.states.find({ order: { updatedAt: 'DESC' }, take: 1 });
    if (!state.length) {
      const created = await this.states.save(
        this.states.create({ scenario: SimulationScenario.NORMAL }),
      );
      state = [created];
    }
    this.cachedScenario = state[0].scenario;
  }

  listScenarios() {
    return Object.values(SimulationScenario).map((scenario) => ({
      scenario,
      description: SCENARIO_DESCRIPTIONS[scenario],
      active: scenario === this.cachedScenario,
    }));
  }

  async getActiveScenario(): Promise<SimulationScenario> {
    return this.cachedScenario;
  }

  async activate(scenario: SimulationScenario, activatedBy?: string) {
    const existing = await this.states.find({
      order: { updatedAt: 'DESC' },
      take: 1,
    });
    if (existing[0]) {
      await this.states.update(
        { id: existing[0].id },
        { scenario, activatedBy: activatedBy ?? null },
      );
    } else {
      await this.states.save(
        this.states.create({ scenario, activatedBy: activatedBy ?? null }),
      );
    }
    this.cachedScenario = scenario;
    await this.log(scenario, 'activate', { activatedBy });
    return { scenario, message: 'Scenario activated' };
  }

  async reset() {
    return this.activate(SimulationScenario.NORMAL, 'reset');
  }

  async updateTransferStatus(id: string, status: TransferStatus) {
    const transfer = await this.transfersService.updateStatus(id, status);
    await this.log(this.cachedScenario, 'update_transfer_status', {
      transferId: id,
      status,
    });
    return this.transfersService.toResponse(transfer);
  }

  async getLogs() {
    const items = await this.logs.find({
      order: { createdAt: 'DESC' },
      take: 100,
    });
    return items.map((log) => ({
      id: log.id,
      scenario: log.scenario,
      action: log.action,
      details: log.details,
      createdAt: log.createdAt.toISOString(),
    }));
  }

  async log(
    scenario: SimulationScenario,
    action: string,
    details?: Record<string, unknown> | null,
  ) {
    await this.logs.save(
      this.logs.create({
        scenario,
        action,
        details: details ?? null,
      }),
    );
  }
}
