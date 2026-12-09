import { Injectable } from '@nestjs/common';
import type { Actor } from '../../shared/actor.js';
import { TaskAccessDeniedError } from '../domain/task.errors.js';
import { canDelete } from '../domain/task.policy.js';
import { TaskRepository } from '../domain/task.repository.js';
import { GetTaskUseCase } from './get-task.use-case.js';

@Injectable()
export class DeleteTaskUseCase {
  constructor(
    private readonly tasks: TaskRepository,
    private readonly getTask: GetTaskUseCase,
  ) {}

  async execute(actor: Actor, id: string): Promise<void> {
    const task = await this.getTask.execute(actor, id);
    if (!canDelete(actor, task)) throw new TaskAccessDeniedError('You are not allowed to delete this task');
    await this.tasks.softDelete(id);
  }
}
