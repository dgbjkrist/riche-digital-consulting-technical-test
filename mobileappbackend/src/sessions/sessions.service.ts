import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { IsNull, Repository } from 'typeorm';
import { Session } from './entities/session.entity.js';

@Injectable()
export class SessionsService {
  constructor(
    @InjectRepository(Session)
    private readonly sessions: Repository<Session>,
  ) {}

  create(data: {
    userId: string;
    deviceId: string | null;
    refreshTokenHash: string;
    expiresAt: Date;
    userAgent: string | null;
    ipAddress: string | null;
  }) {
    return this.sessions.save(
      this.sessions.create({
        ...data,
        revokedAt: null,
        lastSeenAt: new Date(),
      }),
    );
  }

  findByRefreshHash(refreshTokenHash: string) {
    return this.sessions.findOne({ where: { refreshTokenHash } });
  }

  listActive(userId: string) {
    return this.sessions.find({
      where: { userId, revokedAt: IsNull() },
      order: { createdAt: 'DESC' },
    });
  }

  async getForUser(id: string, userId: string) {
    const session = await this.sessions.findOne({ where: { id, userId } });
    if (!session) {
      throw new NotFoundException('Session not found');
    }
    return session;
  }

  async revoke(id: string, userId: string) {
    const result = await this.sessions.update(
      { id, userId, revokedAt: IsNull() },
      { revokedAt: new Date() },
    );
    if (!result.affected) {
      throw new NotFoundException('Session not found or already revoked');
    }
    return { message: 'Session revoked' };
  }

  async revokeAllForUser(userId: string) {
    await this.sessions.update(
      { userId, revokedAt: IsNull() },
      { revokedAt: new Date() },
    );
  }

  toResponse(session: Session) {
    return {
      id: session.id,
      deviceId: session.deviceId,
      expiresAt: session.expiresAt.toISOString(),
      revokedAt: session.revokedAt?.toISOString() ?? null,
      userAgent: session.userAgent,
      ipAddress: session.ipAddress,
      createdAt: session.createdAt.toISOString(),
      lastSeenAt: session.lastSeenAt?.toISOString() ?? null,
    };
  }
}
