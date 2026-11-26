import { ApiProperty } from '@nestjs/swagger';
import { IsEnum } from 'class-validator';
import { TransferStatus } from '../../transfers/entities/transfer.entity.js';

export class UpdateTransferStatusDto {
  @ApiProperty({ enum: TransferStatus })
  @IsEnum(TransferStatus)
  status!: TransferStatus;
}
