export interface AppEnv {
  port: number;
  databaseUrl: string;
  oidcIssuer: string;
  oidcDiscoveryUrl: string;
  oidcAudience: string;
  oidcClientId: string;
  assistantModel: string;
}

export function loadEnv(source: NodeJS.ProcessEnv = process.env): AppEnv {
  const required = ['DATABASE_URL', 'OIDC_ISSUER', 'OIDC_AUDIENCE'] as const;
  const missing = required.filter((key) => !source[key]);
  if (missing.length > 0) {
    throw new Error(
      `Missing required environment variables: ${missing.join(', ')}`,
    );
  }
  return {
    port: Number(source.PORT ?? 3000),
    databaseUrl: source.DATABASE_URL!,
    oidcIssuer: source.OIDC_ISSUER!.replace(/\/$/, ''),
    oidcDiscoveryUrl: (
      source.OIDC_DISCOVERY_URL ?? source.OIDC_ISSUER!
    ).replace(/\/$/, ''),
    oidcAudience: source.OIDC_AUDIENCE!,
    oidcClientId: source.OIDC_CLIENT_ID ?? 'taskops-mobile',
    assistantModel: source.ANTHROPIC_MODEL ?? 'claude-opus-5-5',
  };
}

export const APP_ENV = Symbol('APP_ENV');
