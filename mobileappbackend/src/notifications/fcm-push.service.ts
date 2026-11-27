import { Injectable, Logger, OnModuleInit } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { readFileSync, existsSync } from 'node:fs';
import { cert, getApps, initializeApp, type App } from 'firebase-admin/app';
import { getMessaging } from 'firebase-admin/messaging';

export type FcmPushPayload = {
  token: string;
  title: string;
  body: string;
  data?: Record<string, string>;
};

@Injectable()
export class FcmPushService implements OnModuleInit {
  private readonly logger = new Logger(FcmPushService.name);
  private app: App | null = null;

  constructor(private readonly configService: ConfigService) {}

  onModuleInit() {
    this.bootstrap();
  }

  private bootstrap() {
    if (getApps().length > 0) {
      this.app = getApps()[0]!;
      return;
    }

    const jsonInline = this.configService.get<string>('firebase.serviceAccountJson');
    const jsonPath = this.configService.get<string>('firebase.serviceAccountPath');

    try {
      let serviceAccount: Record<string, unknown> | null = null;
      if (jsonInline?.trim()) {
        serviceAccount = JSON.parse(jsonInline) as Record<string, unknown>;
      } else if (jsonPath && existsSync(jsonPath)) {
        serviceAccount = JSON.parse(
          readFileSync(jsonPath, 'utf8'),
        ) as Record<string, unknown>;
      }

      if (!serviceAccount) {
        this.logger.warn(
          'FCM disabled: set FIREBASE_SERVICE_ACCOUNT_JSON or FIREBASE_SERVICE_ACCOUNT_PATH',
        );
        return;
      }

      this.app = initializeApp({
        credential: cert(serviceAccount as Parameters<typeof cert>[0]),
      });
      this.logger.log('Firebase Admin initialized — FCM pushes enabled');
    } catch (error) {
      this.logger.error('Failed to init Firebase Admin', error as Error);
      this.app = null;
    }
  }

  get isReady() {
    return this.app !== null;
  }

  async send(payload: FcmPushPayload): Promise<boolean> {
    if (!this.app) {
      this.logger.warn(
        `FCM skip (not configured): ${payload.title} → ${payload.token.slice(0, 16)}…`,
      );
      return false;
    }
    if (payload.token.startsWith('fake-fcm-token')) {
      this.logger.warn(`FCM skip (fake token): ${payload.title}`);
      return false;
    }

    const data: Record<string, string> = {};
    for (const [key, value] of Object.entries(payload.data ?? {})) {
      data[key] = String(value);
    }

    try {
      // Client (firebase_messaging 17) registers a Firebase Installation ID.
      // Admin `token` accepts FID during the FCM transition period.
      const id = await getMessaging(this.app).send({
        token: payload.token,
        notification: {
          title: payload.title,
          body: payload.body,
        },
        data,
        android: {
          priority: 'high',
          notification: {
            channelId: 'transfers',
            clickAction: 'FLUTTER_NOTIFICATION_CLICK',
          },
        },
        apns: {
          payload: {
            aps: {
              sound: 'default',
              contentAvailable: true,
            },
          },
        },
      });
      this.logger.log(`FCM sent ${id} → ${payload.token.slice(0, 16)}…`);
      return true;
    } catch (error) {
      this.logger.error(
        `FCM send failed for ${payload.token.slice(0, 16)}…`,
        error as Error,
      );
      return false;
    }
  }
}
