import { Injectable } from '@nestjs/common';
import type { Actor } from '../../shared/actor.js';
import type { Task, TaskPriority } from '../domain/task.js';
import { InvalidTaskError, TaskAccessDeniedError } from '../domain/task.errors.js';
import { canCreate } from '../domain/task.policy.js';
import { MemberDirectory, TaskRepository } from '../domain/task.repository.js';
import { assertAssigneeIn } from './assignee-rule.js';

export interface CreateTaskInput {
  title: string;
  description?: string;
  priority?: TaskPriority;
  department?: string;
  dueDate?: Date;
  assigneeId?: string;
}

@Injectable()
export class CreateTaskUseCase {
  constructor(
    private readonly tasks: TaskRepository,
    private readonly members: MemberDirectory,
  ) {}

  async execute(actor: Actor, input: CreateTaskInput): Promise<Task> {
    const department = input.department ?? actor.department;
    if (!department) throw new InvalidTaskError('department is required');
    if (!canCreate(actor, department)) {
      throw new TaskAccessDeniedError('You can only create tasks in your own department');
    }
    await assertAssigneeIn(this.members, department, input.assigneeId);
    return this.tasks.create({ ...input, department, createdById: actor.id });
  }
}
