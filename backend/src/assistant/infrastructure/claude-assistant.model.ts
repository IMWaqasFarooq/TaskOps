import Anthropic from '@anthropic-ai/sdk';
import { betaZodTool } from '@anthropic-ai/sdk/helpers/beta/zod';
import { Inject, Injectable, Logger } from '@nestjs/common';
import { APP_ENV, type AppEnv } from '../../config/env.js';
import { systemPrompt } from '../application/system-prompt.js';
import {
  AssistantBusyError,
  AssistantModel,
  AssistantUnavailableError,
  type AssistantTool,
  type ChatTurn,
} from '../domain/assistant.js';

@Injectable()
export class ClaudeAssistantModel extends AssistantModel {
  private readonly logger = new Logger(ClaudeAssistantModel.name);
  private client?: Anthropic;

  constructor(@Inject(APP_ENV) private readonly env: AppEnv) {
    super();
  }

  async reply(turns: ChatTurn[], tools: AssistantTool[]): Promise<string> {
    try {
      this.client ??= new Anthropic();
      const message = await this.client.beta.messages.toolRunner({
        model: this.env.assistantModel,
        max_tokens: 16000,
        max_iterations: 8,
        output_config: { effort: 'medium' },
        betas: ['server-side-fallback-2026-07-01'],
        fallbacks: 'default',
        system: systemPrompt(),
        tools: tools.map((tool) =>
          betaZodTool({
            name: tool.name,
            description: tool.description,
            inputSchema: tool.inputSchema,
            run: (input) => tool.execute(input),
          }),
        ),
        messages: turns.map(({ role, content }) => ({ role, content })),
      });

      if (message.stop_reason === 'refusal') return "Sorry, I can't help with that request.";
      const text = message.content
        .flatMap((block) => (block.type === 'text' ? [block.text] : []))
        .join('\n')
        .trim();
      return text || "I couldn't finish that. Try a more specific request.";
    } catch (error) {
      throw this.translate(error);
    }
  }

  private translate(error: unknown): unknown {
    if (error instanceof Anthropic.RateLimitError) return new AssistantBusyError();
    if (error instanceof Anthropic.AuthenticationError || error instanceof Anthropic.PermissionDeniedError) {
      this.logger.error('Anthropic credentials are missing or invalid');
      return new AssistantUnavailableError();
    }
    if (error instanceof Anthropic.APIError) {
      this.logger.error(`Anthropic API error ${error.status}: ${error.message}`);
      return new AssistantUnavailableError();
    }
    if (error instanceof Error && /api key|credentials/i.test(error.message)) {
      this.logger.error(error.message);
      return new AssistantUnavailableError();
    }
    return error;
  }
}
