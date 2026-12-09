import { Body, Controller, HttpCode, Post, UseInterceptors } from '@nestjs/common';
import { ApiBearerAuth, ApiOkResponse, ApiTags, ApiTooManyRequestsResponse } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import type { AuthUser } from '../../auth/auth-user.js';
import { CurrentUser } from '../../auth/decorators.js';
import { AskAssistantUseCase } from '../application/ask-assistant.use-case.js';
import { AskAssistantDto, AssistantReplyDto } from './assistant.dto.js';
import { AssistantErrorsInterceptor } from './assistant-errors.interceptor.js';

@ApiTags('assistant')
@ApiBearerAuth()
@Controller('assistant')
@UseInterceptors(AssistantErrorsInterceptor)
@Throttle({ default: { limit: 10, ttl: 60_000 } })
export class AssistantController {
  constructor(private readonly ask: AskAssistantUseCase) {}

  @Post()
  @HttpCode(200)
  @ApiOkResponse({ type: AssistantReplyDto })
  @ApiTooManyRequestsResponse({ description: 'More than 10 messages a minute' })
  async reply(@CurrentUser() user: AuthUser, @Body() body: AskAssistantDto): Promise<AssistantReplyDto> {
    return { reply: await this.ask.execute(user, body.messages) };
  }
}
