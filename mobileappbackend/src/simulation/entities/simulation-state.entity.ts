import {
  Column,
  CreateDateColumn,
  Entity,
  PrimaryGeneratedColumn,
  UpdateDateColumn,
} from 'typeorm';

export enum SimulationScenario {
  NORMAL = 'NORMAL',
  SLOW_30S = 'SLOW_30S',
  TIMEOUT = 'TIMEOUT',
  ACCEPT_THEN_DISCONNECT = 'ACCEPT_THEN_DISCONNECT',
  NETWORK_CUT = 'NETWORK_CUT',
  HTTP_500 = 'HTTP_500',
  HTTP_503 = 'HTTP_503',
  SESSION_EXPIRED = 'SESSION_EXPIRED',
  SESSION_REVOKED = 'SESSION_REVOKED',
}

@Entity('simulation_state')
export class SimulationState {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column({
    type: 'enum',
    enum: SimulationScenario,
    default: SimulationScenario.NORMAL,
  })
  scenario: SimulationScenario;

  @Column({ name: 'activated_by', type: 'varchar', nullable: true })
  activatedBy: string | null;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' })
  createdAt: Date;

  @UpdateDateColumn({ name: 'updated_at', type: 'timestamptz' })
  updatedAt: Date;
}
