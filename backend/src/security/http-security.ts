import type { NestExpressApplication } from '@nestjs/platform-express';
import type { NextFunction, Request, Response } from 'express';
import helmet from 'helmet';
import type { AppEnv } from '../config/env.js';

const apiHeaders = helmet({
  contentSecurityPolicy: { directives: { defaultSrc: ["'none'"], frameAncestors: ["'none'"] } },
});

const docsHeaders = helmet({
  contentSecurityPolicy: {
    directives: {
      scriptSrc: ["'self'", "'unsafe-inline'"],
      connectSrc: ["'self'", '*'],
      formAction: ["'self'", '*'],
      upgradeInsecureRequests: null,
    },
  },
});

export function applyHttpSecurity(app: NestExpressApplication, env: AppEnv): void {
  if (env.trustProxy > 0) app.set('trust proxy', env.trustProxy);
  app.use((req: Request, res: Response, next: NextFunction) =>
    (req.path.startsWith('/docs') ? docsHeaders : apiHeaders)(req, res, next),
  );
  app.useBodyParser('json', { limit: '100kb' });
  app.enableCors({
    origin: env.corsOrigins.length > 0 ? env.corsOrigins : false,
    methods: ['GET', 'POST', 'PATCH', 'DELETE'],
    allowedHeaders: ['Authorization', 'Content-Type', 'Accept', 'Mcp-Protocol-Version'],
    maxAge: 600,
  });
}
