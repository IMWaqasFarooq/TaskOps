import type * as z from 'zod/v4';

export interface ChatTurn {
  role: 'user' | 'assistant';
  content: string;
}

export interface AssistantTool {
  name: string;
  description: string;
  inputSchema: z.ZodObject;
  execute(input: unknown): Promise<string>;
}

export abstract class AssistantModel {
  abstract reply(turns: ChatTurn[], tools: AssistantTool[]): Promise<string>;
}

export class AssistantError extends Error {}

export class InvalidConversationError extends AssistantError {}

export class AssistantUnavailableError extends AssistantError {
  constructor(message = 'The assistant is not available right now') {
    super(message);
  }
}

export class AssistantBusyError extends AssistantError {
  constructor() {
    super('The assistant is busy, try again shortly');
  }
}
