import {
  Injectable,
  Logger,
  UnauthorizedException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import { InjectRepository } from '@nestjs/typeorm';
import { IsNull, MoreThan, Repository } from 'typeorm';
import { OtpCode } from './entities/otp-code.entity.js';
import { UsersService } from '../users/users.service.js';
import { SessionsService } from '../sessions/sessions.service.js';
import { DevicesService } from '../devices/devices.service.js';
import {
  generateOtpCode,
  generateRefreshToken,
  sha256,
  safeEqual,
} from '../common/utils/crypto.util.js';
import type { RequestOtpDto } from './dto/request-otp.dto.js';
import type { VerifyOtpDto } from './dto/verify-otp.dto.js';

@Injectable()
export class AuthService {
  private readonly logger = new Logger(AuthService.name);

  constructor(
    private readonly configService: ConfigService,
    private readonly jwtService: JwtService,
    private readonly usersService: UsersService,
    private readonly sessionsService: SessionsService,
    private readonly devicesService: DevicesService,
    @InjectRepository(OtpCode)
    private readonly otpCodes: Repository<OtpCode>,
  ) {}

  async requestOtp(dto: RequestOtpDto) {
    const length = this.configService.get<number>('otp.length') ?? 6;
    const ttlSeconds = this.configService.get<number>('otp.ttlSeconds') ?? 300;
    const code = generateOtpCode(length);
    const expiresAt = new Date(Date.now() + ttlSeconds * 1000);

    await this.otpCodes.save(
      this.otpCodes.create({
        phoneNumber: dto.phoneNumber,
        codeHash: sha256(code),
        expiresAt,
        consumedAt: null,
        attemptCount: 0,
      }),
    );

    this.logger.log(`OTP generated for ${dto.phoneNumber}`);

    const exposeCode =
      this.configService.get<boolean>('otpExposeInResponse') ?? false;
    if (exposeCode) {
      this.logger.warn(`OTP_EXPOSE ${dto.phoneNumber} => ${code}`);
    }

    return {
      message: 'OTP sent',
      expiresIn: ttlSeconds,
      ...(exposeCode ? { devCode: code } : {}),
    };
  }

  async verifyOtp(
    dto: VerifyOtpDto,
    meta?: { userAgent?: string; ipAddress?: string },
  ) {
    const otp = await this.otpCodes.findOne({
      where: {
        phoneNumber: dto.phoneNumber,
        consumedAt: IsNull(),
        expiresAt: MoreThan(new Date()),
      },
      order: { createdAt: 'DESC' },
    });

    if (!otp) {
      throw new UnauthorizedException('Invalid or expired OTP');
    }

    await this.otpCodes.increment({ id: otp.id }, 'attemptCount', 1);

    if (!safeEqual(otp.codeHash, sha256(dto.code))) {
      throw new UnauthorizedException('Invalid or expired OTP');
    }

    await this.otpCodes.update({ id: otp.id }, { consumedAt: new Date() });

    const { user } = await this.usersService.findOrCreateByPhone(
      dto.phoneNumber,
    );

    let deviceDbId: string | null = null;
    if (dto.deviceId) {
      const device = await this.devicesService.register(user.id, {
        externalDeviceId: dto.deviceId,
      });
      deviceDbId = device.id;
    }

    return this.issueTokens(user, deviceDbId, meta);
  }

  async refresh(refreshToken: string) {
    const hash = sha256(refreshToken);
    const session = await this.sessionsService.findByRefreshHash(hash);
    if (!session || session.revokedAt) {
      throw new UnauthorizedException('Invalid refresh token');
    }
    if (session.expiresAt.getTime() < Date.now()) {
      throw new UnauthorizedException('Refresh token expired');
    }

    await this.sessionsService.revoke(session.id, session.userId);

    const user = await this.usersService.findById(session.userId);
    if (!user) {
      throw new UnauthorizedException('User not found');
    }

    return this.issueTokens(user, session.deviceId, {
      userAgent: session.userAgent ?? undefined,
      ipAddress: session.ipAddress ?? undefined,
    });
  }

  async logout(sessionId: string, userId: string) {
    await this.sessionsService.revoke(sessionId, userId);
    return { message: 'Logged out' };
  }

  async logoutAll(userId: string) {
    await this.sessionsService.revokeAllForUser(userId);
    return { message: 'All sessions revoked' };
  }

  async me(userId: string) {
    const user = await this.usersService.findById(userId);
    if (!user) {
      throw new UnauthorizedException('User not found');
    }
    return {
      id: user.id,
      phoneNumber: user.phoneNumber,
      displayName: user.displayName,
      balance: user.balance,
      currency: 'XOF',
      createdAt: user.createdAt.toISOString(),
    };
  }

  private async issueTokens(
    user: { id: string; phoneNumber: string; balance: number },
    deviceId: string | null,
    meta?: { userAgent?: string; ipAddress?: string },
  ) {
    const accessTtl =
      this.configService.get<number>('jwt.accessTtlSeconds') ?? 900;
    const refreshTtl =
      this.configService.get<number>('jwt.refreshTtlSeconds') ?? 2_592_000;
    const refreshToken = generateRefreshToken();

    const session = await this.sessionsService.create({
      userId: user.id,
      deviceId,
      refreshTokenHash: sha256(refreshToken),
      expiresAt: new Date(Date.now() + refreshTtl * 1000),
      userAgent: meta?.userAgent ?? null,
      ipAddress: meta?.ipAddress ?? null,
    });

    const accessToken = await this.jwtService.signAsync(
      {
        sub: user.id,
        phoneNumber: user.phoneNumber,
        sessionId: session.id,
        deviceId,
      },
      {
        secret: this.configService.getOrThrow<string>('jwt.accessSecret'),
        expiresIn: accessTtl,
      },
    );

    return {
      accessToken,
      refreshToken,
      expiresIn: accessTtl,
      user: {
        id: user.id,
        phoneNumber: user.phoneNumber,
        balance: user.balance,
        currency: 'XOF',
      },
    };
  }
}
