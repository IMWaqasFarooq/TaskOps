import { Logger } from '@nestjs/common';
import * as z from 'zod/v4';
import type { AppEnv } from '../../config/env.js';
import { AssistantUnavailableError, type AssistantTool } from '../domain/assistant.js';
import { OllamaAssistantModel } from './ollama-assistant.model.js';

const env = { ollamaUrl: 'http://ollama.test', assistantModel: 'qwen2.5:7b' } as AppEnv;

const reply = (message: object) =>
  new Response(JSON.stringify({ message: { role: 'assistant', content: '', ...message } }));

describe('OllamaAssistantModel', () => {
  const execute = vi.fn();
  const tools: AssistantTool[] = [
    { name: 'list_tasks', description: 'List tasks', inputSchema: z.object({ limit: z.number().optional() }), execute },
  ];
  let fetchMock: ReturnType<typeof vi.fn>;
  let model: OllamaAssistantModel;

  beforeEach(() => {
    execute.mockReset();
    fetchMock = vi.fn();
    vi.stubGlobal('fetch', fetchMock);
    model = new OllamaAssistantModel(env);
  });

  afterEach(() => vi.unstubAllGlobals());

  it('runs requested tools and returns the final answer', async () => {
    execute.mockResolvedValue('[{"title":"Inspect slab"}]');
    fetchMock
      .mockResolvedValueOnce(reply({ tool_calls: [{ function: { name: 'list_tasks', arguments: { limit: 5 } } }] }))
      .mockResolvedValueOnce(reply({ content: 'You have one task: Inspect slab.' }));

    await expect(model.reply([{ role: 'user', content: 'What do I have?' }], tools)).resolves.toBe(
      'You have one task: Inspect slab.',
    );

    expect(execute).toHaveBeenCalledWith({ limit: 5 });
    const [url, init] = fetchMock.mock.calls[1];
    expect(url).toBe('http://ollama.test/api/chat');
    const body = JSON.parse(init.body);
    expect(body.model).toBe('qwen2.5:7b');
    expect(body.tools[0].function).toMatchObject({ name: 'list_tasks', parameters: { type: 'object' } });
    expect(body.messages.at(-1)).toEqual({
      role: 'tool',
      tool_name: 'list_tasks',
      content: '[{"title":"Inspect slab"}]',
    });
  });

  it('sends tool errors back to the model instead of failing', async () => {
    execute.mockRejectedValue(new Error('Task not found'));
    fetchMock
      .mockResolvedValueOnce(reply({ tool_calls: [{ function: { name: 'list_tasks', arguments: {} } }] }))
      .mockResolvedValueOnce(reply({ content: 'That task does not exist.' }));

    await model.reply([{ role: 'user', content: 'Show task 1' }], tools);

    expect(JSON.parse(fetchMock.mock.calls[1][1].body).messages.at(-1).content).toBe('Error: Task not found');
  });

  it('reports Ollama being down as unavailable', async () => {
    fetchMock.mockRejectedValue(new TypeError('fetch failed'));
    vi.spyOn(Logger.prototype, 'error').mockImplementation(() => undefined);

    await expect(model.reply([{ role: 'user', content: 'Hi' }], tools)).rejects.toBeInstanceOf(
      AssistantUnavailableError,
    );
  });
});
