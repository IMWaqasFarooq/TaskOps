import type { NewTask, Task, TaskChanges, TaskPage, TaskQuery } from './task.js';

export abstract class TaskRepository {
  abstract findActive(id: string): Promise<Task | null>;
  abstract list(query: TaskQuery): Promise<TaskPage>;
  abstract create(task: NewTask): Promise<Task>;
  abstract update(id: string, changes: TaskChanges): Promise<Task>;
  abstract softDelete(id: string): Promise<void>;
}

export abstract class MemberDirectory {
  abstract departmentOf(userId: string): Promise<string | null>;
}
