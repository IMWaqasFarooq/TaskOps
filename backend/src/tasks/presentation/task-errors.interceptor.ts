import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
  type CallHandler,
  type ExecutionContext,
  type NestInterceptor,
} from '@nestjs/common';
import { catchError, throwError } from 'rxjs';
import { InvalidTaskError, TaskAccessDeniedError, TaskNotFoundError } from '../domain/task.errors.js';

@Injectable()
export class TaskErrorsInterceptor implements NestInterceptor {
  intercept(_context: ExecutionContext, next: CallHandler) {
    return next.handle().pipe(catchError((error: unknown) => throwError(() => toHttpError(error))));
  }
}

export function toHttpError(error: unknown): unknown {
  if (error instanceof TaskNotFoundError) return new NotFoundException(error.message);
  if (error instanceof TaskAccessDeniedError) return new ForbiddenException(error.message);
  if (error instanceof InvalidTaskError) return new BadRequestException(error.message);
  return error;
}
