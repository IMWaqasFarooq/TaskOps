import { randomUUID } from 'node:crypto';
import { TaskPriority, TaskStatus, type NewTask, type Task, type TaskChanges, type TaskPage, type TaskQuery } from '../domain/task.js';
import { MemberDirectory, TaskRepository } from '../domain/task.repository.js';

export class InMemoryTaskRepository extends TaskRepository {
  readonly tasks = new Map<string, Task & { deleted?: boolean }>();

  async findActive(id: string): Promise<Task | null> {
    const task = this.tasks.get(id);
    return task && !task.deleted ? task : null;
  }

  async list({ scope, status, limit }: TaskQuery): Promise<TaskPage> {
    const items = [...this.tasks.values()]
      .filter((t) => !t.deleted && (!status || t.status === status))
      .filter((t) => {
        if (scope.kind === 'department') return t.department === scope.department;
        if (scope.kind === 'involving') return t.assigneeId === scope.userId || t.createdById === scope.userId;
        return true;
      });
    return { items: items.slice(0, limit), nextCursor: null };
  }

  async create(input: NewTask): Promise<Task> {
    const now = new Date();
    const task: Task = {
      id: randomUUID(),
      title: input.title,
      description: input.description ?? null,
      status: TaskStatus.Todo,
      priority: input.priority ?? TaskPriority.Medium,
      department: input.department,
      dueDate: input.dueDate ?? null,
      createdById: input.createdById,
      assigneeId: input.assigneeId ?? null,
      createdAt: now,
      updatedAt: now,
    };
    this.tasks.set(task.id, task);
    return task;
  }

  async update(id: string, changes: TaskChanges): Promise<Task> {
    const defined = Object.fromEntries(Object.entries(changes).filter(([, v]) => v !== undefined));
    const task = { ...this.tasks.get(id)!, ...defined, updatedAt: new Date() };
    this.tasks.set(id, task);
    return task;
  }

  async softDelete(id: string): Promise<void> {
    this.tasks.get(id)!.deleted = true;
  }
}

export class InMemoryMemberDirectory extends MemberDirectory {
  constructor(private readonly departments: Record<string, string>) {
    super();
  }

  async departmentOf(userId: string): Promise<string | null> {
    return this.departments[userId] ?? null;
  }
}
