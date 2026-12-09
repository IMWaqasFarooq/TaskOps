import { Injectable } from '@nestjs/common';
import type { Actor } from '../../shared/actor.js';
import {
  AssistantModel,
  InvalidConversationError,
  type ChatTurn,
} from '../domain/assistant.js';
import { TaskToolbox } from './task-toolbox.js';

@Injectable()
export class AskAssistantUseCase {
  constructor(
    private readonly model: AssistantModel,
    private readonly toolbox: TaskToolbox,
  ) {}

  execute(actor: Actor, turns: ChatTurn[]): Promise<string> {
    if (turns.at(-1)?.role !== 'user') {
      throw new InvalidConversationError(
        'The last message must come from the user',
      );
    }
    return this.model.reply(turns, this.toolbox.forActor(actor));
  }
}
