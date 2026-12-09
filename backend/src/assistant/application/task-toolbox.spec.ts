import { Logger } from '@nestjs/common';
import { Role, type Actor } from '../../shared/actor.js';
import { CreateTaskUseCase } from '../../tasks/application/create-task.use-case.js';
import { GetTaskUseCase } from '../../tasks/application/get-task.use-case.js';
import { ListTasksUseCase } from '../../tasks/application/list-tasks.use-case.js';
import { UpdateTaskUseCase } from '../../tasks/application/update-task.use-case.js';
import { TaskStatus } from '../../tasks/domain/task.js';
import {
  TaskAccessDeniedError,
  TaskNotFoundError,
} from '../../tasks/domain/task.errors.js';
import {
  InMemoryMemberDirectory,
  InMemoryTaskRepository,
} from '../../tasks/testing/in-memory-task.repository.js';
import type { AssistantTool } from '../domain/assistant.js';
import { TaskToolbox } from './task-toolbox.js';

const bob: Actor = {
  id: 'bob',
  roles: [Role.Manager],
  department: 'engineering',
};
const carol: Actor = {
  id: 'carol',
  roles: [Role.Member],
  department: 'engineering',
};
const dave: Actor = {
  id: 'dave',
  roles: [Role.Member],
  department: 'operations',
};

describe('TaskToolbox', () => {
  let repo: InMemoryTaskRepository;
  let toolbox: TaskToolbox;

  const tool = (actor: Actor, name: string): AssistantTool =>
    toolbox.forActor(actor).find((t) => t.name === name)!;
  const call = async (actor: Actor, name: string, input: unknown) =>
    JSON.parse(await tool(actor, name).execute(input));

  beforeEach(() => {
    repo = new InMemoryTaskRepository();
    const members = new InMemoryMemberDirectory({
      bob: 'engineering',
      carol: 'engineering',
      dave: 'operations',
    });
    const get = new GetTaskUseCase(repo);
    toolbox = new TaskToolbox(
      new ListTasksUseCase(repo),
      get,
      new CreateTaskUseCase(repo, members),
      new UpdateTaskUseCase(repo, members, get),
    );
  });

  it('exposes the four task tools', () => {
    expect(toolbox.forActor(bob).map((t) => t.name)).toEqual([
      'list_tasks',
      'get_task',
      'create_task',
      'update_task',
    ]);
  });

  it('creates and lists tasks as the actor', async () => {
    const created = await call(bob, 'create_task', {
      title: 'Inspect slab',
      dueDate: '2026-12-31T00:00:00Z',
    });
    expect(created).toMatchObject({
      title: 'Inspect slab',
      department: 'engineering',
      createdById: 'bob',
    });
    expect(created.dueDate).toBe('2026-12-31T00:00:00.000Z');

    const listed = await call(bob, 'list_tasks', {});
    expect(listed.map((t: { title: string }) => t.title)).toContain(
      'Inspect slab',
    );
    expect(listed[0]).not.toHaveProperty('description');
  });

  it('applies the same access rules as the REST API', async () => {
    const task = await repo.create({
      title: 'Ops only',
      department: 'operations',
      createdById: 'someone',
      assigneeId: 'dave',
    });

    await expect(
      tool(carol, 'get_task').execute({ id: task.id }),
    ).rejects.toBeInstanceOf(TaskNotFoundError);
    await expect(
      tool(dave, 'update_task').execute({
        id: task.id,
        title: 'Renamed by member',
      }),
    ).rejects.toBeInstanceOf(TaskAccessDeniedError);

    const updated = await call(dave, 'update_task', {
      id: task.id,
      status: TaskStatus.Done,
    });
    expect(updated.status).toBe(TaskStatus.Done);
  });

  it('rejects input that does not match the schema', async () => {
    await expect(
      tool(bob, 'get_task').execute({ id: 'not-a-uuid' }),
    ).rejects.toThrow(/Invalid input/);
    await expect(
      tool(bob, 'update_task').execute({
        id: crypto.randomUUID(),
        status: 'ARCHIVED',
      }),
    ).rejects.toThrow(/Invalid input/);
  });

  it('hides unexpected failures from the model', async () => {
    vi.spyOn(Logger.prototype, 'error').mockImplementation(() => undefined);
    vi.spyOn(repo, 'list').mockRejectedValue(
      new Error('connection refused at 10.0.0.5'),
    );
    await expect(tool(bob, 'list_tasks').execute({})).rejects.toThrow(
      'The tool failed unexpectedly',
    );
  });
});
