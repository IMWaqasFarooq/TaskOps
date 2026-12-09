import { Injectable } from '@nestjs/common';
import type { Actor } from '../../shared/actor.js';
import type { Task } from '../domain/task.js';
import { TaskNotFoundError } from '../domain/task.errors.js';
import { canRead } from '../domain/task.policy.js';
import { TaskRepository } from '../domain/task.repository.js';

@Injectable()
export class GetTaskUseCase {
  constructor(private readonly tasks: TaskRepository) {}

  async execute(actor: Actor, id: string): Promise<Task> {
    const task = await this.tasks.findActive(id);
    if (!task || !canRead(actor, task)) throw new TaskNotFoundError();
    return task;
  }
}
