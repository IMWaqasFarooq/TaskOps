import { Injectable } from '@nestjs/common';
import type { Actor } from '../../shared/actor.js';
import type { TaskPage, TaskStatus } from '../domain/task.js';
import { visibleScope } from '../domain/task.policy.js';
import { TaskRepository } from '../domain/task.repository.js';

export interface ListTasksInput {
  status?: TaskStatus;
  cursor?: string;
  limit: number;
}

@Injectable()
export class ListTasksUseCase {
  constructor(private readonly tasks: TaskRepository) {}

  execute(actor: Actor, input: ListTasksInput): Promise<TaskPage> {
    return this.tasks.list({ scope: visibleScope(actor), ...input });
  }
}
