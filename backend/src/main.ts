import { ValidationPipe } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
import { existsSync } from 'node:fs';
import { AppModule } from './app.module.js';
import { loadEnv } from './config/env.js';

if (existsSync('.env')) process.loadEnvFile('.env');

async function bootstrap() {
  const env = loadEnv();
  const app = await NestFactory.create(AppModule);

  app.enableShutdownHooks();
  app.useGlobalPipes(
    new ValidationPipe({ whitelist: true, forbidNonWhitelisted: true, transform: true }),
  );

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

  await app.listen(env.port);
}
await bootstrap();
