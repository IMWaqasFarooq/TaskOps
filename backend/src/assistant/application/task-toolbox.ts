import { Injectable, Logger } from '@nestjs/common';
import * as z from 'zod/v4';
import type { Actor } from '../../shared/actor.js';
import { CreateTaskUseCase } from '../../tasks/application/create-task.use-case.js';
import { GetTaskUseCase } from '../../tasks/application/get-task.use-case.js';
import { ListTasksUseCase } from '../../tasks/application/list-tasks.use-case.js';
import { UpdateTaskUseCase } from '../../tasks/application/update-task.use-case.js';
import {
  TaskPriority,
  TaskStatus,
  type Task,
} from '../../tasks/domain/task.js';
import { TaskError } from '../../tasks/domain/task.errors.js';
import type { AssistantTool } from '../domain/assistant.js';

const taskId = z.uuid().describe('Task id');
const dueDate = z.iso.datetime({ offset: true }).describe('ISO 8601 date-time');
const assigneeId = z
  .uuid()
  .describe('User id of the assignee, must be in the task department');

const listInput = z.object({
  status: z.enum(TaskStatus).optional(),
  limit: z.number().int().min(1).max(50).optional().describe('Defaults to 20'),
});

const getInput = z.object({ id: taskId });

const createInput = z.object({
  title: z.string().min(3).max(200),
  description: z.string().max(5000).optional(),
  priority: z.enum(TaskPriority).optional(),
  dueDate: dueDate.optional(),
  assigneeId: assigneeId.optional(),
});

const updateInput = z.object({
  id: taskId,
  title: z.string().min(3).max(200).optional(),
  description: z.string().max(5000).optional(),
  status: z.enum(TaskStatus).optional(),
  priority: z.enum(TaskPriority).optional(),
  dueDate: dueDate.optional(),
  assigneeId: assigneeId.optional(),
});

@Injectable()
export class TaskToolbox {
  private readonly logger = new Logger(TaskToolbox.name);

  constructor(
    private readonly listTasks: ListTasksUseCase,
    private readonly getTask: GetTaskUseCase,
    private readonly createTask: CreateTaskUseCase,
    private readonly updateTask: UpdateTaskUseCase,
  ) {}

  forActor(actor: Actor): AssistantTool[] {
    return [
      this.define(
        'list_tasks',
        'List the tasks the current user is allowed to see, newest first. Use it to find task ids before reading or changing a task.',
        listInput,
        async ({ status, limit }) => {
          const page = await this.listTasks.execute(actor, {
            status,
            limit: limit ?? 20,
          });
          return page.items.map(summary);
        },
      ),
      this.define(
        'get_task',
        'Get one task with its full description.',
        getInput,
        ({ id }) => this.getTask.execute(actor, id),
      ),
      this.define(
        'create_task',
        "Create a task in the current user's department.",
        createInput,
        ({ dueDate, ...rest }) =>
          this.createTask.execute(actor, {
            ...rest,
            dueDate: dueDate ? new Date(dueDate) : undefined,
          }),
      ),
      this.define(
        'update_task',
        'Change a task. Members may only change the status of tasks assigned to them. Only send the fields that change.',
        updateInput,
        ({ id, dueDate, ...rest }) =>
          this.updateTask.execute(actor, id, {
            ...rest,
            dueDate: dueDate ? new Date(dueDate) : undefined,
          }),
      ),
    ];
  }

  private define<S extends z.ZodObject>(
    name: string,
    description: string,
    inputSchema: S,
    run: (input: z.infer<S>) => Promise<unknown>,
  ): AssistantTool {
    return {
      name,
      description,
      inputSchema,
      execute: async (input) => {
        const parsed = inputSchema.safeParse(input);
        if (!parsed.success)
          throw new Error(`Invalid input: ${z.prettifyError(parsed.error)}`);
        try {
          return JSON.stringify(await run(parsed.data));
        } catch (error) {
          if (error instanceof TaskError) throw error;
          this.logger.error(
            `Tool ${name} failed`,
            error instanceof Error ? error.stack : error,
          );
          throw new Error('The tool failed unexpectedly');
        }
      },
    };
  }
}

function summary(task: Task) {
  const { id, title, status, priority, department, dueDate, assigneeId } = task;
  return { id, title, status, priority, department, dueDate, assigneeId };
}
