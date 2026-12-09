import { Body, Controller, Get, Injectable, Post, type CanActivate, type ExecutionContext } from '@nestjs/common';
import { APP_GUARD } from '@nestjs/core';
import type { NestExpressApplication } from '@nestjs/platform-express';
import { Test } from '@nestjs/testing';
import { Throttle } from '@nestjs/throttler';
import request from 'supertest';
import type { AppEnv } from '../config/env.js';
import { applyHttpSecurity } from './http-security.js';
import { requestTracker, SecurityModule } from './security.module.js';

@Injectable()
class FakeAuthGuard implements CanActivate {
  canActivate(context: ExecutionContext): boolean {
    const req = context.switchToHttp().getRequest<{ headers: Record<string, string>; user?: { id: string } }>();
    if (req.headers['x-user']) req.user = { id: req.headers['x-user'] };
    return true;
  }
}

@Controller()
class ProbeController {
  @Get('ping')
  ping() {
    return { ok: true };
  }

  @Post('echo')
  echo(@Body() body: unknown) {
    return body;
  }

  @Get('limited')
  @Throttle({ default: { limit: 2, ttl: 60_000 } })
  limited() {
    return { ok: true };
  }
}

const env = { corsOrigins: ['https://app.taskops.dev'], trustProxy: 0 } as unknown as AppEnv;

describe('HTTP security', () => {
  let app: NestExpressApplication;

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({
      imports: [SecurityModule],
      controllers: [ProbeController],
      providers: [{ provide: APP_GUARD, useClass: FakeAuthGuard }],
    }).compile();
    app = moduleRef.createNestApplication<NestExpressApplication>();
    applyHttpSecurity(app, env);
    await app.init();
  });

  afterAll(() => app.close());

  it('sends strict security headers on API responses', async () => {
    const res = await request(app.getHttpServer()).get('/ping').expect(200);

    expect(res.headers['content-security-policy']).toContain("default-src 'none'");
    expect(res.headers['x-content-type-options']).toBe('nosniff');
    expect(res.headers['strict-transport-security']).toBeDefined();
    expect(res.headers['x-powered-by']).toBeUndefined();
  });

  it('only allows configured CORS origins', async () => {
    const allowed = await request(app.getHttpServer()).get('/ping').set('Origin', 'https://app.taskops.dev');
    const denied = await request(app.getHttpServer()).get('/ping').set('Origin', 'https://evil.example');

    expect(allowed.headers['access-control-allow-origin']).toBe('https://app.taskops.dev');
    expect(denied.headers['access-control-allow-origin']).toBeUndefined();
  });

  it('rejects oversized JSON bodies', async () => {
    await request(app.getHttpServer())
      .post('/echo')
      .send({ text: 'x'.repeat(150_000) })
      .expect(413);
  });

  it('rate limits each user separately', async () => {
    const server = app.getHttpServer();
    await request(server).get('/limited').set('x-user', 'bob').expect(200);
    await request(server).get('/limited').set('x-user', 'bob').expect(200);
    await request(server).get('/limited').set('x-user', 'bob').expect(429);
    await request(server).get('/limited').set('x-user', 'carol').expect(200);
  });

  it('tracks anonymous callers by IP', () => {
    expect(requestTracker({ ip: '10.0.0.1' })).toBe('ip:10.0.0.1');
    expect(requestTracker({ ip: '10.0.0.1', user: { id: 'u1' } })).toBe('user:u1');
  });
});
