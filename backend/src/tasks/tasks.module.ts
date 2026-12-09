import { Module } from '@nestjs/common';
import { CreateTaskUseCase } from './application/create-task.use-case.js';
import { DeleteTaskUseCase } from './application/delete-task.use-case.js';
import { GetTaskUseCase } from './application/get-task.use-case.js';
import { ListTasksUseCase } from './application/list-tasks.use-case.js';
import { UpdateTaskUseCase } from './application/update-task.use-case.js';
import { MemberDirectory, TaskRepository } from './domain/task.repository.js';
import { PrismaMemberDirectory, PrismaTaskRepository } from './infrastructure/prisma-task.repository.js';
import { TasksController } from './presentation/tasks.controller.js';

@Module({
  controllers: [TasksController],
  providers: [
    { provide: TaskRepository, useClass: PrismaTaskRepository },
    { provide: MemberDirectory, useClass: PrismaMemberDirectory },
    ListTasksUseCase,
    GetTaskUseCase,
    CreateTaskUseCase,
    UpdateTaskUseCase,
    DeleteTaskUseCase,
  ],
  exports: [ListTasksUseCase, GetTaskUseCase, CreateTaskUseCase, UpdateTaskUseCase],
})
export class TasksModule {}
