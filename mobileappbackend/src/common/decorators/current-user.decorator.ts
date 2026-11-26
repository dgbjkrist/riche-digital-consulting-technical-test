import { createParamDecorator, type ExecutionContext } from '@nestjs/common';

export type AuthUser = {
  id: string;
  phoneNumber: string;
  sessionId: string;
  deviceId: string | null;
};

export const CurrentUser = createParamDecorator(
  (_data: unknown, ctx: ExecutionContext): AuthUser => {
    const request = ctx.switchToHttp().getRequest<{ user: AuthUser }>();
    return request.user;
  },
);
