import { Injectable } from '@nestjs/common';
import type { Actor } from '../../shared/actor.js';
import type { Task, TaskChanges } from '../domain/task.js';
import { TaskAccessDeniedError } from '../domain/task.errors.js';
import { canUpdate } from '../domain/task.policy.js';
import { MemberDirectory, TaskRepository } from '../domain/task.repository.js';
import { assertAssigneeIn } from './assignee-rule.js';
import { GetTaskUseCase } from './get-task.use-case.js';

@Injectable()
export class UpdateTaskUseCase {
  constructor(
    private readonly tasks: TaskRepository,
    private readonly members: MemberDirectory,
    private readonly getTask: GetTaskUseCase,
  ) {}

  async execute(actor: Actor, id: string, changes: TaskChanges): Promise<Task> {
    const task = await this.getTask.execute(actor, id);
    if (!canUpdate(actor, task, changes)) {
      throw new TaskAccessDeniedError('You are not allowed to make this change');
    }
    await assertAssigneeIn(this.members, task.department, changes.assigneeId);
    return this.tasks.update(id, changes);
  }
}
