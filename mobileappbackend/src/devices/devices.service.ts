import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { IsNull, Repository } from 'typeorm';
import { Device } from './entities/device.entity.js';
import type { RegisterDeviceDto } from './dto/register-device.dto.js';

@Injectable()
export class DevicesService {
  constructor(
    @InjectRepository(Device)
    private readonly devices: Repository<Device>,
  ) {}

  async register(userId: string, dto: RegisterDeviceDto) {
    const existing = await this.devices.findOne({
      where: { userId, externalDeviceId: dto.externalDeviceId },
    });
    if (existing) {
      await this.devices.update(
        { id: existing.id },
        {
          name: dto.name ?? existing.name,
          platform: dto.platform ?? existing.platform,
          appVersion: dto.appVersion ?? existing.appVersion,
          revokedAt: null,
        },
      );
      return this.devices.findOneByOrFail({ id: existing.id });
    }

    return this.devices.save(
      this.devices.create({
        userId,
        externalDeviceId: dto.externalDeviceId,
        name: dto.name ?? null,
        platform: dto.platform ?? null,
        appVersion: dto.appVersion ?? null,
        revokedAt: null,
      }),
    );
  }

  list(userId: string) {
    return this.devices.find({
      where: { userId, revokedAt: IsNull() },
      order: { createdAt: 'DESC' },
    });
  }

  async revoke(id: string, userId: string) {
    const result = await this.devices.update(
      { id, userId, revokedAt: IsNull() },
      { revokedAt: new Date() },
    );
    if (!result.affected) {
      throw new NotFoundException('Device not found');
    }
    return { message: 'Device unlinked' };
  }

  toResponse(device: Device) {
    return {
      id: device.id,
      externalDeviceId: device.externalDeviceId,
      name: device.name,
      platform: device.platform,
      appVersion: device.appVersion,
      createdAt: device.createdAt.toISOString(),
    };
  }
}
