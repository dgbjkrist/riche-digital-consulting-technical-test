import {
  Column,
  CreateDateColumn,
  Entity,
  PrimaryGeneratedColumn,
  UpdateDateColumn,
} from 'typeorm';

@Entity('users')
export class User {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column({ name: 'phone_number', unique: true })
  phoneNumber: string;

  @Column({ name: 'display_name', type: 'varchar', nullable: true })
  displayName: string | null;

  /** Wallet balance in minor units (XOF francs, integer). */
  @Column({ type: 'int', default: 0 })
  balance: number;

  /** True once the 20_000 welcome bonus has been credited. */
  @Column({ name: 'welcome_bonus_granted', default: false })
  welcomeBonusGranted: boolean;

  /** True once the welcome FCM push has been sent. */
  @Column({ name: 'welcome_push_sent', default: false })
  welcomePushSent: boolean;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' })
  createdAt: Date;

  @UpdateDateColumn({ name: 'updated_at', type: 'timestamptz' })
  updatedAt: Date;
}
