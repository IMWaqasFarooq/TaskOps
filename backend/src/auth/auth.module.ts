import { Module } from '@nestjs/common';
import { APP_GUARD } from '@nestjs/core';
import { UsersModule } from '../users/users.module.js';
import { AuthGuard } from './auth.guard.js';
import {
  discoverJwks,
  JWKS_RESOLVER,
  TokenVerifier,
} from './token-verifier.js';

@Module({
  imports: [UsersModule],
  providers: [
    { provide: JWKS_RESOLVER, useValue: discoverJwks },
    TokenVerifier,
    { provide: APP_GUARD, useClass: AuthGuard },
  ],
})
export class AuthModule {}
