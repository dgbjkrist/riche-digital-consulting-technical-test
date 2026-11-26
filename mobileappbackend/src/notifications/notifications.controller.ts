import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
} from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { NotificationsService } from './notifications.service.js';
import { RegisterFcmDto } from './dto/register-fcm.dto.js';
import {
  CurrentUser,
  type AuthUser,
} from '../common/decorators/current-user.decorator.js';

@ApiTags('notifications')
@ApiBearerAuth()
@Controller('notifications')
export class NotificationsController {
  constructor(private readonly notificationsService: NotificationsService) {}

  @Post('devices/register')
  @HttpCode(200)
  async registerDevice(
    @CurrentUser() user: AuthUser,
    @Body() dto: RegisterFcmDto,
  ) {
    const device = await this.notificationsService.registerDevice(user.id, dto);
    return {
      id: device.id,
      token: device.token,
      platform: device.platform,
      deviceId: device.deviceId,
    };
  }

  @Delete('devices/:id')
  unregisterDevice(
    @CurrentUser() user: AuthUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.notificationsService.unregisterDevice(id, user.id);
  }

  @Get()
  list(@CurrentUser() user: AuthUser) {
    return this.notificationsService.list(user.id);
  }

  @Patch(':id/read')
  markRead(
    @CurrentUser() user: AuthUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.notificationsService.markRead(id, user.id);
  }
}
