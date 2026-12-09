import { Controller, Get, Module } from '@nestjs/common';
import { APP_GUARD } from '@nestjs/core';
import { ApiTags } from '@nestjs/swagger';
import { AuthGuard } from './auth/auth.guard.js';
import { Public } from './auth/decorators.js';
import { discoverJwks, JWKS_RESOLVER, TokenVerifier } from './auth/token-verifier.js';
import { APP_ENV, loadEnv } from './config/env.js';
import { PrismaModule } from './prisma/prisma.service.js';
import { TasksController } from './tasks/tasks.controller.js';
import { TasksService } from './tasks/tasks.service.js';
import { UsersController } from './users/users.controller.js';
import { UsersService } from './users/users.service.js';

@ApiTags('health')
@Controller('health')
class HealthController {
  @Get()
  @Public()
  check() {
    return { status: 'ok' };
  }
}

@Module({
  imports: [PrismaModule],
  controllers: [HealthController, UsersController, TasksController],
  providers: [
    { provide: APP_ENV, useFactory: () => loadEnv() },
    { provide: JWKS_RESOLVER, useValue: discoverJwks },
    TokenVerifier,
    UsersService,
    TasksService,
    { provide: APP_GUARD, useClass: AuthGuard },
  ],
})
export class AppModule {}
