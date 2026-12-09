import {
  BadRequestException,
  HttpException,
  HttpStatus,
  Injectable,
  ServiceUnavailableException,
  type CallHandler,
  type ExecutionContext,
  type NestInterceptor,
} from '@nestjs/common';
import { catchError, throwError } from 'rxjs';
import {
  AssistantBusyError,
  AssistantUnavailableError,
  InvalidConversationError,
} from '../domain/assistant.js';

@Injectable()
export class AssistantErrorsInterceptor implements NestInterceptor {
  intercept(_context: ExecutionContext, next: CallHandler) {
    return next
      .handle()
      .pipe(
        catchError((error: unknown) => throwError(() => toHttpError(error))),
      );
  }
}

function toHttpError(error: unknown): unknown {
  if (error instanceof InvalidConversationError)
    return new BadRequestException(error.message);
  if (error instanceof AssistantBusyError)
    return new HttpException(error.message, HttpStatus.TOO_MANY_REQUESTS);
  if (error instanceof AssistantUnavailableError)
    return new ServiceUnavailableException(error.message);
  return error;
}
