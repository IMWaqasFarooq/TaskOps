export abstract class TaskError extends Error {}

export class TaskNotFoundError extends TaskError {
  constructor() {
    super('Task not found');
  }
}

export class TaskAccessDeniedError extends TaskError {}

export class InvalidTaskError extends TaskError {}
