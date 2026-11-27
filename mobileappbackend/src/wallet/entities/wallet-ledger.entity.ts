import {
  Column,
  CreateDateColumn,
  Entity,
  Index,
  PrimaryGeneratedColumn,
} from 'typeorm';

export enum WalletLedgerType {
  WELCOME_BONUS = 'WELCOME_BONUS',
  TRANSFER_DEBIT = 'TRANSFER_DEBIT',
  TRANSFER_CREDIT = 'TRANSFER_CREDIT',
  TRANSFER_REFUND = 'TRANSFER_REFUND',
}

@Entity('wallet_ledger')
@Index(['userId', 'createdAt'])
export class WalletLedger {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column({ name: 'user_id' })
  userId: string;

  @Column({ type: 'enum', enum: WalletLedgerType })
  type: WalletLedgerType;

  /** Signed amount: positive = credit, negative = debit. */
  @Column({ type: 'int' })
  amount: number;

  @Column({ name: 'balance_after', type: 'int' })
  balanceAfter: number;

  @Column({ name: 'transfer_id', type: 'uuid', nullable: true })
  transferId: string | null;

  @Column({ type: 'varchar', nullable: true })
  description: string | null;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' })
  createdAt: Date;
}
