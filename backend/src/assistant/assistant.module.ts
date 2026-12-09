import { Module } from '@nestjs/common';
import { TasksModule } from '../tasks/tasks.module.js';
import { AskAssistantUseCase } from './application/ask-assistant.use-case.js';
import { TaskToolbox } from './application/task-toolbox.js';
import { AssistantModel } from './domain/assistant.js';
import { ClaudeAssistantModel } from './infrastructure/claude-assistant.model.js';
import { AssistantController } from './presentation/assistant.controller.js';
import { McpController } from './presentation/mcp.controller.js';

@Module({
  imports: [TasksModule],
  controllers: [AssistantController, McpController],
  providers: [
    TaskToolbox,
    AskAssistantUseCase,
    { provide: AssistantModel, useClass: ClaudeAssistantModel },
  ],
})
export class AssistantModule {}
