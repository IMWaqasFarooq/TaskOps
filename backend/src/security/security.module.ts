import { Module } from '@nestjs/common';
import { APP_GUARD } from '@nestjs/core';
import { ThrottlerGuard, ThrottlerModule } from '@nestjs/throttler';

interface ThrottledRequest {
  ip?: string;
  user?: { id: string };
}

export const requestTracker = (req: Record<string, unknown>): string => {
  const { user, ip } = req as ThrottledRequest;
  return user ? `user:${user.id}` : `ip:${ip ?? 'unknown'}`;
};

@Module({
  imports: [
    ThrottlerModule.forRoot({
      throttlers: [{ name: 'default', ttl: 60_000, limit: 120 }],
      getTracker: requestTracker,
    }),
  ],
  providers: [{ provide: APP_GUARD, useClass: ThrottlerGuard }],
})
export class SecurityModule {}
