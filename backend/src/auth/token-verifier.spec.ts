import { UnauthorizedException } from '@nestjs/common';
import { createLocalJWKSet, exportJWK, generateKeyPair, SignJWT, type CryptoKey } from 'jose';
import type { AppEnv } from '../config/env.js';
import { TokenVerifier } from './token-verifier.js';

const env: AppEnv = {
  port: 3000,
  databaseUrl: 'postgresql://unused',
  oidcIssuer: 'https://idp.example.com/realms/taskops',
  oidcDiscoveryUrl: 'https://idp.example.com/realms/taskops',
  oidcAudience: 'taskops-api',
  oidcClientId: 'taskops-mobile',
  assistantProvider: 'claude',
  assistantModel: 'claude-opus-5-5',
  ollamaUrl: 'http://localhost:11434',
  corsOrigins: [],
  apiDocs: false,
  trustProxy: 0,
};

describe('TokenVerifier', () => {
  let privateKey: CryptoKey;
  let verifier: TokenVerifier;

  beforeAll(async () => {
    const pair = await generateKeyPair('RS256');
    privateKey = pair.privateKey;
    const jwk = { ...(await exportJWK(pair.publicKey)), kid: 'test-key', alg: 'RS256' };
    const jwks = createLocalJWKSet({ keys: [jwk] });
    verifier = new TokenVerifier(env, async () => jwks);
  });

  const sign = (overrides: { iss?: string; aud?: string; exp?: string | number; key?: CryptoKey } = {}) =>
    new SignJWT({ realm_access: { roles: ['manager'] } })
      .setProtectedHeader({ alg: 'RS256', kid: 'test-key' })
      .setSubject('user-123')
      .setIssuer(overrides.iss ?? env.oidcIssuer)
      .setAudience(overrides.aud ?? env.oidcAudience)
      .setIssuedAt()
      .setExpirationTime(overrides.exp ?? '5m')
      .sign(overrides.key ?? privateKey);

  it('accepts a valid token and returns its claims', async () => {
    const claims = await verifier.verify(await sign());
    expect(claims.sub).toBe('user-123');
  });

  it('rejects a token for another audience', async () => {
    await expect(verifier.verify(await sign({ aud: 'other-api' }))).rejects.toThrow(
      new UnauthorizedException('Invalid token claim: aud'),
    );
  });

  it('rejects a token from another issuer', async () => {
    await expect(verifier.verify(await sign({ iss: 'https://evil.example.com' }))).rejects.toThrow(
      'Invalid token claim: iss',
    );
  });

  it('rejects an expired token beyond clock tolerance', async () => {
    const expiredAt = Math.floor(Date.now() / 1000) - 120;
    await expect(verifier.verify(await sign({ exp: expiredAt }))).rejects.toThrow('Token expired');
  });

  it('rejects a token signed by an unknown key', async () => {
    const attacker = await generateKeyPair('RS256');
    await expect(verifier.verify(await sign({ key: attacker.privateKey }))).rejects.toThrow('Invalid token');
  });

  it('rejects an unsigned (alg: none) token', async () => {
    const header = Buffer.from(JSON.stringify({ alg: 'none' })).toString('base64url');
    const body = Buffer.from(JSON.stringify({ sub: 'x', iss: env.oidcIssuer, aud: env.oidcAudience })).toString('base64url');
    await expect(verifier.verify(`${header}.${body}.`)).rejects.toBeInstanceOf(UnauthorizedException);
  });
});
