import { ValidationPipe } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import type { NestExpressApplication } from '@nestjs/platform-express';
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
import { existsSync } from 'node:fs';
import { AppModule } from './app.module.js';
import { loadEnv, type AppEnv } from './config/env.js';
import { applyHttpSecurity } from './security/http-security.js';

if (existsSync('.env')) process.loadEnvFile('.env');

async function bootstrap() {
  const env = loadEnv();
  const app = await NestFactory.create<NestExpressApplication>(AppModule);

  applyHttpSecurity(app, env);
  app.enableShutdownHooks();
  app.useGlobalPipes(
    new ValidationPipe({ whitelist: true, forbidNonWhitelisted: true, transform: true }),
  );

  if (env.apiDocs) setupDocs(app, env);
  await app.listen(env.port);
}

function setupDocs(app: NestExpressApplication, env: AppEnv) {
  const oidc = `${env.oidcIssuer}/protocol/openid-connect`;
  const config = new DocumentBuilder()
    .setTitle('TaskOps API')
    .setDescription('Enterprise task platform: OIDC SSO, RBAC/ABAC, cursor pagination.')
    .setVersion('0.1.0')
    .addBearerAuth()
    .addOAuth2({
      type: 'oauth2',
      flows: {
        authorizationCode: {
          authorizationUrl: `${oidc}/auth`,
          tokenUrl: `${oidc}/token`,
          scopes: { openid: 'OpenID Connect' },
        },
      },
    })
    .build();
  SwaggerModule.setup('docs', app, SwaggerModule.createDocument(app, config), {
    swaggerOptions: {
      persistAuthorization: true,
      initOAuth: { clientId: env.oidcClientId, usePkceWithAuthorizationCodeGrant: true },
    },
  });
}

await bootstrap();
