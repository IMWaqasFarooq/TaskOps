import { Role, type Actor } from '../../shared/actor.js';
import {
  AssistantModel,
  InvalidConversationError,
  type AssistantTool,
  type ChatTurn,
} from '../domain/assistant.js';
import { AskAssistantUseCase } from './ask-assistant.use-case.js';
import type { TaskToolbox } from './task-toolbox.js';

const bob: Actor = {
  id: 'bob',
  roles: [Role.Manager],
  department: 'engineering',
};

class FakeModel extends AssistantModel {
  calls: { turns: ChatTurn[]; tools: AssistantTool[] }[] = [];

  async reply(turns: ChatTurn[], tools: AssistantTool[]): Promise<string> {
    this.calls.push({ turns, tools });
    return 'You have 2 open tasks.';
  }
}

describe('AskAssistantUseCase', () => {
  const tools = [{ name: 'list_tasks' }] as AssistantTool[];
  const toolbox = { forActor: vi.fn(() => tools) } as unknown as TaskToolbox;
  let model: FakeModel;
  let useCase: AskAssistantUseCase;

  beforeEach(() => {
    model = new FakeModel();
    useCase = new AskAssistantUseCase(model, toolbox);
  });

  it("passes the conversation and the actor's tools to the model", async () => {
    const turns: ChatTurn[] = [{ role: 'user', content: 'What is open?' }];

    await expect(useCase.execute(bob, turns)).resolves.toBe(
      'You have 2 open tasks.',
    );
    expect(toolbox.forActor).toHaveBeenCalledWith(bob);
    expect(model.calls[0]).toEqual({ turns, tools });
  });

  it('requires the conversation to end with the user', () => {
    expect(() =>
      useCase.execute(bob, [
        { role: 'user', content: 'Hi' },
        { role: 'assistant', content: 'Hello' },
      ]),
    ).toThrow(InvalidConversationError);
    expect(model.calls).toHaveLength(0);
  });
});
