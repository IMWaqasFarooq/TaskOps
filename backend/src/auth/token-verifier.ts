import { Inject, Injectable, Logger, UnauthorizedException } from '@nestjs/common';
import { createRemoteJWKSet, errors, jwtVerify, type JWTPayload, type JWTVerifyGetKey } from 'jose';
import { APP_ENV, type AppEnv } from '../config/env.js';

export const JWKS_RESOLVER = Symbol('JWKS_RESOLVER');

export async function discoverJwks(baseUrl: string): Promise<JWTVerifyGetKey> {
  const response = await fetch(`${baseUrl}/.well-known/openid-configuration`);
  if (!response.ok) {
    throw new Error(`OIDC discovery failed for ${baseUrl}: HTTP ${response.status}`);
  }
  const { jwks_uri: jwksUri } = (await response.json()) as { jwks_uri: string };
  return createRemoteJWKSet(new URL(jwksUri));
}

@Injectable()
export class TokenVerifier {
  private readonly logger = new Logger(TokenVerifier.name);
  private keys?: Promise<JWTVerifyGetKey>;

  constructor(
    @Inject(APP_ENV) private readonly env: AppEnv,
    @Inject(JWKS_RESOLVER) private readonly resolveJwks: (baseUrl: string) => Promise<JWTVerifyGetKey>,
  ) {}

  async verify(token: string): Promise<JWTPayload> {
    try {
      const { payload } = await jwtVerify(token, await this.getKeys(), {
        issuer: this.env.oidcIssuer,
        audience: this.env.oidcAudience,
        algorithms: ['RS256', 'ES256'],
        clockTolerance: 30,
      });
      return payload;
    } catch (error) {
      if (error instanceof errors.JOSEError) {
        throw new UnauthorizedException(describe(error));
      }
      // don't cache a failed discovery, retry on next request
      this.keys = undefined;
      this.logger.error('Token verification failed unexpectedly', error as Error);
      throw new UnauthorizedException('Unable to verify token');
    }
  }

  private getKeys(): Promise<JWTVerifyGetKey> {
    this.keys ??= this.resolveJwks(this.env.oidcDiscoveryUrl);
    return this.keys;
  }
}

function describe(error: errors.JOSEError): string {
  if (error instanceof errors.JWTExpired) return 'Token expired';
  if (error instanceof errors.JWTClaimValidationFailed) return `Invalid token claim: ${error.claim}`;
  return 'Invalid token';
}
