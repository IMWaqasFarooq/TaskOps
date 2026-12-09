import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
  UseInterceptors,
} from '@nestjs/common';
import { ApiBearerAuth, ApiNoContentResponse, ApiOAuth2, ApiTags } from '@nestjs/swagger';
import type { AuthUser } from '../../auth/auth-user.js';
import { CurrentUser } from '../../auth/decorators.js';
import { CreateTaskUseCase } from '../application/create-task.use-case.js';
import { DeleteTaskUseCase } from '../application/delete-task.use-case.js';
import { GetTaskUseCase } from '../application/get-task.use-case.js';
import { ListTasksUseCase } from '../application/list-tasks.use-case.js';
import { UpdateTaskUseCase } from '../application/update-task.use-case.js';
import { CreateTaskDto, ListTasksQuery, UpdateTaskDto } from './task.dto.js';
import { TaskErrorsInterceptor } from './task-errors.interceptor.js';

const toDate = (value?: string) => (value ? new Date(value) : undefined);

@ApiTags('tasks')
@ApiBearerAuth()
@ApiOAuth2(['openid'])
@UseInterceptors(TaskErrorsInterceptor)
@Controller('tasks')
export class TasksController {
  constructor(
    private readonly listTasks: ListTasksUseCase,
    private readonly getTask: GetTaskUseCase,
    private readonly createTask: CreateTaskUseCase,
    private readonly updateTask: UpdateTaskUseCase,
    private readonly deleteTask: DeleteTaskUseCase,
  ) {}

  @Get()
  list(@CurrentUser() user: AuthUser, @Query() query: ListTasksQuery) {
    return this.listTasks.execute(user, query);
  }

  @Get(':id')
  get(@CurrentUser() user: AuthUser, @Param('id', ParseUUIDPipe) id: string) {
    return this.getTask.execute(user, id);
  }

  @Post()
  create(@CurrentUser() user: AuthUser, @Body() dto: CreateTaskDto) {
    return this.createTask.execute(user, { ...dto, dueDate: toDate(dto.dueDate) });
  }

  @Patch(':id')
  update(@CurrentUser() user: AuthUser, @Param('id', ParseUUIDPipe) id: string, @Body() dto: UpdateTaskDto) {
    return this.updateTask.execute(user, id, { ...dto, dueDate: toDate(dto.dueDate) });
  }

  @Delete(':id')
  @HttpCode(204)
  @ApiNoContentResponse()
  remove(@CurrentUser() user: AuthUser, @Param('id', ParseUUIDPipe) id: string) {
    return this.deleteTask.execute(user, id);
  }
}
