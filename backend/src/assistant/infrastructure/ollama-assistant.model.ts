import { Inject, Injectable, Logger } from '@nestjs/common';
import * as z from 'zod/v4';
import { APP_ENV, type AppEnv } from '../../config/env.js';
import { systemPrompt } from '../application/system-prompt.js';
import { AssistantModel, AssistantUnavailableError, type AssistantTool, type ChatTurn } from '../domain/assistant.js';

const MAX_ROUNDS = 8;
const GAVE_UP = "I couldn't finish that. Try a more specific request.";

interface OllamaToolCall {
  function: { name: string; arguments: Record<string, unknown> };
}

interface OllamaMessage {
  role: 'system' | 'user' | 'assistant' | 'tool';
  content: string;
  tool_calls?: OllamaToolCall[];
  tool_name?: string;
}

@Injectable()
export class OllamaAssistantModel extends AssistantModel {
  private readonly logger = new Logger(OllamaAssistantModel.name);

  constructor(@Inject(APP_ENV) private readonly env: AppEnv) {
    super();
  }

  async reply(turns: ChatTurn[], tools: AssistantTool[]): Promise<string> {
    const messages: OllamaMessage[] = [{ role: 'system', content: systemPrompt() }, ...turns];
    const definitions = tools.map((tool) => ({
      type: 'function',
      function: { name: tool.name, description: tool.description, parameters: z.toJSONSchema(tool.inputSchema) },
    }));

    for (let round = 0; round < MAX_ROUNDS; round++) {
      const message = await this.chat(messages, definitions);
      messages.push(message);
      if (!message.tool_calls?.length) return message.content.trim() || GAVE_UP;

      for (const call of message.tool_calls) {
        messages.push({
          role: 'tool',
          tool_name: call.function.name,
          content: await this.run(tools, call),
        });
      }
    }
    return GAVE_UP;
  }

  private async run(tools: AssistantTool[], call: OllamaToolCall): Promise<string> {
    const tool = tools.find((t) => t.name === call.function.name);
    if (!tool) return `Error: unknown tool ${call.function.name}`;
    try {
      return await tool.execute(call.function.arguments);
    } catch (error) {
      return `Error: ${error instanceof Error ? error.message : 'the tool failed'}`;
    }
  }

  private async chat(messages: OllamaMessage[], tools: unknown[]): Promise<OllamaMessage> {
    let response: Response;
    try {
      response = await fetch(`${this.env.ollamaUrl}/api/chat`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ model: this.env.assistantModel, messages, tools, stream: false }),
        signal: AbortSignal.timeout(120_000),
      });
    } catch (error) {
      this.logger.error(`Ollama is not reachable at ${this.env.ollamaUrl}: ${String(error)}`);
      throw new AssistantUnavailableError();
    }
    if (!response.ok) {
      this.logger.error(`Ollama returned ${response.status}: ${await response.text()}`);
      throw new AssistantUnavailableError();
    }
    const body = (await response.json()) as { message: OllamaMessage };
    return body.message;
  }
}
