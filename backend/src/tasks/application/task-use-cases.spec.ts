import { Role, type Actor } from '../../shared/actor.js';
import { TaskStatus } from '../domain/task.js';
import { InvalidTaskError, TaskAccessDeniedError, TaskNotFoundError } from '../domain/task.errors.js';
import { CreateTaskUseCase } from './create-task.use-case.js';
import { DeleteTaskUseCase } from './delete-task.use-case.js';
import { GetTaskUseCase } from './get-task.use-case.js';
import { InMemoryMemberDirectory, InMemoryTaskRepository } from '../testing/in-memory-task.repository.js';
import { ListTasksUseCase } from './list-tasks.use-case.js';
import { UpdateTaskUseCase } from './update-task.use-case.js';

const bob: Actor = { id: 'bob', roles: [Role.Manager], department: 'engineering' };
const carol: Actor = { id: 'carol', roles: [Role.Member], department: 'engineering' };
const dave: Actor = { id: 'dave', roles: [Role.Member], department: 'operations' };

describe('task use cases', () => {
  let repo: InMemoryTaskRepository;
  let create: CreateTaskUseCase;
  let get: GetTaskUseCase;
  let update: UpdateTaskUseCase;
  let remove: DeleteTaskUseCase;
  let list: ListTasksUseCase;

  beforeEach(() => {
    repo = new InMemoryTaskRepository();
    const members = new InMemoryMemberDirectory({ bob: 'engineering', carol: 'engineering', dave: 'operations' });
    get = new GetTaskUseCase(repo);
    create = new CreateTaskUseCase(repo, members);
    update = new UpdateTaskUseCase(repo, members, get);
    remove = new DeleteTaskUseCase(repo, get);
    list = new ListTasksUseCase(repo);
  });

  describe('create', () => {
    it("defaults to the creator's department", async () => {
      const task = await create.execute(bob, { title: 'Inspect slab', assigneeId: 'carol' });
      expect(task).toMatchObject({ department: 'engineering', createdById: 'bob', status: TaskStatus.Todo });
    });

    it('rejects other departments', async () => {
      await expect(create.execute(bob, { title: 'Ops', department: 'operations' })).rejects.toBeInstanceOf(
        TaskAccessDeniedError,
      );
    });

    it('rejects an assignee from another department', async () => {
      await expect(create.execute(bob, { title: 'Cross', assigneeId: 'dave' })).rejects.toBeInstanceOf(
        InvalidTaskError,
      );
    });

    it('requires a department when the actor has none', async () => {
      const contractor: Actor = { id: 'x', roles: [Role.Member], department: null };
      await expect(create.execute(contractor, { title: 'abc' })).rejects.toThrow('department is required');
    });
  });

  describe('update', () => {
    it('lets the assignee move the status', async () => {
      const task = await create.execute(bob, { title: 'Inspect slab', assigneeId: 'carol' });
      const updated = await update.execute(carol, task.id, { status: TaskStatus.Done, dueDate: undefined });
      expect(updated.status).toBe(TaskStatus.Done);
    });

    it('stops the assignee from editing other fields', async () => {
      const task = await create.execute(bob, { title: 'Inspect slab', assigneeId: 'carol' });
      await expect(update.execute(carol, task.id, { title: 'renamed' })).rejects.toBeInstanceOf(TaskAccessDeniedError);
    });

    it('hides tasks from other departments as not found', async () => {
      const task = await create.execute(bob, { title: 'Inspect slab' });
      await expect(update.execute(dave, task.id, { status: TaskStatus.Done })).rejects.toBeInstanceOf(
        TaskNotFoundError,
      );
    });
  });

  describe('delete', () => {
    it('soft-deletes for managers and then hides the task', async () => {
      const task = await create.execute(bob, { title: 'Inspect slab' });
      await remove.execute(bob, task.id);
      await expect(get.execute(bob, task.id)).rejects.toBeInstanceOf(TaskNotFoundError);
    });

    it('is refused for members', async () => {
      const task = await create.execute(bob, { title: 'Inspect slab', assigneeId: 'carol' });
      await expect(remove.execute(carol, task.id)).rejects.toBeInstanceOf(TaskAccessDeniedError);
    });
  });

  describe('list', () => {
    it("shows members only the tasks they're involved in", async () => {
      await create.execute(bob, { title: 'For carol', assigneeId: 'carol' });
      await create.execute(bob, { title: 'Unassigned' });
      const page = await list.execute(carol, { limit: 20 });
      expect(page.items.map((t) => t.title)).toEqual(['For carol']);
    });
  });
});
