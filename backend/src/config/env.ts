export type AssistantProvider = 'ollama' | 'claude';

export interface AppEnv {
  port: number;
  databaseUrl: string;
  oidcIssuer: string;
  oidcDiscoveryUrl: string;
  oidcAudience: string;
  oidcClientId: string;
  assistantProvider: AssistantProvider;
  assistantModel: string;
  ollamaUrl: string;
}

const DEFAULT_MODELS: Record<AssistantProvider, string> = {
  ollama: 'qwen2.5:7b',
  claude: 'claude-opus-5-5',
};

export function loadEnv(source: NodeJS.ProcessEnv = process.env): AppEnv {
  const required = ['DATABASE_URL', 'OIDC_ISSUER', 'OIDC_AUDIENCE'] as const;
  const missing = required.filter((key) => !source[key]);
  if (missing.length > 0) {
    throw new Error(`Missing required environment variables: ${missing.join(', ')}`);
  }
  const assistantProvider = (source.ASSISTANT_PROVIDER ?? 'ollama') as AssistantProvider;
  if (!(assistantProvider in DEFAULT_MODELS)) {
    throw new Error(`ASSISTANT_PROVIDER must be one of: ${Object.keys(DEFAULT_MODELS).join(', ')}`);
  }
  return {
    port: Number(source.PORT ?? 3000),
    databaseUrl: source.DATABASE_URL!,
    oidcIssuer: source.OIDC_ISSUER!.replace(/\/$/, ''),
    oidcDiscoveryUrl: (source.OIDC_DISCOVERY_URL ?? source.OIDC_ISSUER!).replace(/\/$/, ''),
    oidcAudience: source.OIDC_AUDIENCE!,
    oidcClientId: source.OIDC_CLIENT_ID ?? 'taskops-mobile',
    assistantProvider,
    assistantModel: source.ASSISTANT_MODEL || DEFAULT_MODELS[assistantProvider],
    ollamaUrl: (source.OLLAMA_URL ?? 'http://localhost:11434').replace(/\/$/, ''),
  };
}

export const APP_ENV = Symbol('APP_ENV');
