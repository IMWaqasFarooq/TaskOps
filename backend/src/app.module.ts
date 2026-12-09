import { Module } from '@nestjs/common';
import { AssistantModule } from './assistant/assistant.module.js';
import { AuthModule } from './auth/auth.module.js';
import { AppConfigModule } from './config/config.module.js';
import { HealthController } from './health/health.controller.js';
import { PrismaModule } from './prisma/prisma.service.js';
import { SecurityModule } from './security/security.module.js';
import { TasksModule } from './tasks/tasks.module.js';
import { UsersModule } from './users/users.module.js';

@Module({
  imports: [AppConfigModule, PrismaModule, AuthModule, SecurityModule, UsersModule, TasksModule, AssistantModule],
  controllers: [HealthController],
})
export class AppModule {}
