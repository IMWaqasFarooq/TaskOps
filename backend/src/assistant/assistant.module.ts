import { Module } from '@nestjs/common';
import { APP_ENV, type AppEnv } from '../config/env.js';
import { TasksModule } from '../tasks/tasks.module.js';
import { AskAssistantUseCase } from './application/ask-assistant.use-case.js';
import { TaskToolbox } from './application/task-toolbox.js';
import { AssistantModel } from './domain/assistant.js';
import { ClaudeAssistantModel } from './infrastructure/claude-assistant.model.js';
import { OllamaAssistantModel } from './infrastructure/ollama-assistant.model.js';
import { AssistantController } from './presentation/assistant.controller.js';
import { McpController } from './presentation/mcp.controller.js';

@Module({
  imports: [TasksModule],
  controllers: [AssistantController, McpController],
  providers: [
    TaskToolbox,
    AskAssistantUseCase,
    ClaudeAssistantModel,
    OllamaAssistantModel,
    {
      provide: AssistantModel,
      inject: [APP_ENV, ClaudeAssistantModel, OllamaAssistantModel],
      useFactory: (env: AppEnv, claude: ClaudeAssistantModel, ollama: OllamaAssistantModel) =>
        env.assistantProvider === 'claude' ? claude : ollama,
    },
  ],
})
export class AssistantModule {}
