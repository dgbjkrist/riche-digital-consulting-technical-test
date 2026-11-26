import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsInt,
  IsOptional,
  IsString,
  Length,
  Matches,
  Max,
  Min,
} from 'class-validator';

export class CreateTransferDto {
  @ApiProperty({ example: '+2250700000001' })
  @IsString()
  @Matches(/^\+[1-9]\d{7,14}$/, {
    message: 'recipientPhone must be a valid E.164 number',
  })
  recipientPhone!: string;

  @ApiProperty({ example: 10000 })
  @IsInt()
  @Min(1)
  @Max(50_000_000)
  amount!: number;

  @ApiProperty({ example: 'XOF', default: 'XOF' })
  @IsString()
  @Length(3, 3)
  currency!: string;

  @ApiPropertyOptional({ example: 'Transfert familial' })
  @IsOptional()
  @IsString()
  @Length(0, 255)
  description?: string;
}
