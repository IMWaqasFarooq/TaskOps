import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import type { AuthUser } from '../auth/auth-user.js';
import { PrismaService } from '../prisma/prisma.service.js';
import type { CreateTaskDto, ListTasksQuery, UpdateTaskDto } from './task.dto.js';
import { canCreate, canDelete, canRead, canUpdate, listScope } from './task.policy.js';

@Injectable()
export class TasksService {
  constructor(private readonly prisma: PrismaService) {}

  async list(user: AuthUser, query: ListTasksQuery) {
    const items = await this.prisma.task.findMany({
      where: { ...listScope(user), deletedAt: null, status: query.status },
      orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
      take: query.limit + 1,
      ...(query.cursor ? { cursor: { id: query.cursor }, skip: 1 } : {}),
    });
    const hasMore = items.length > query.limit;
    const page = hasMore ? items.slice(0, query.limit) : items;
    return { items: page, nextCursor: hasMore ? page[page.length - 1].id : null };
  }

  async get(user: AuthUser, id: string) {
    const task = await this.findActive(id);
    // 404 instead of 403 so task ids can't be probed
    if (!canRead(user, task)) throw new NotFoundException('Task not found');
    return task;
  }

  async create(user: AuthUser, dto: CreateTaskDto) {
    const department = dto.department ?? user.department;
    if (!department) throw new BadRequestException('department is required');
    if (!canCreate(user, department)) {
      throw new ForbiddenException('You can only create tasks in your own department');
    }
    await this.assertAssigneeIn(department, dto.assigneeId);

    return this.prisma.task.create({
      data: {
        title: dto.title,
        description: dto.description,
        priority: dto.priority,
        dueDate: dto.dueDate ? new Date(dto.dueDate) : undefined,
        department,
        assigneeId: dto.assigneeId,
        createdById: user.id,
      },
    });
  }

  async update(user: AuthUser, id: string, dto: UpdateTaskDto) {
    const task = await this.get(user, id);
    const change = { ...dto, dueDate: dto.dueDate ? new Date(dto.dueDate) : undefined };
    if (!canUpdate(user, task, change)) {
      throw new ForbiddenException('You are not allowed to make this change');
    }
    await this.assertAssigneeIn(task.department, dto.assigneeId);
    return this.prisma.task.update({ where: { id }, data: change });
  }

  async remove(user: AuthUser, id: string) {
    const task = await this.get(user, id);
    if (!canDelete(user, task)) throw new ForbiddenException('You are not allowed to delete this task');
    await this.prisma.task.update({ where: { id }, data: { deletedAt: new Date() } });
  }

  private async findActive(id: string) {
    const task = await this.prisma.task.findFirst({ where: { id, deletedAt: null } });
    if (!task) throw new NotFoundException('Task not found');
    return task;
  }

  private async assertAssigneeIn(department: string, assigneeId?: string) {
    if (!assigneeId) return;
    const assignee = await this.prisma.user.findUnique({ where: { id: assigneeId } });
    if (assignee?.department !== department) {
      throw new BadRequestException('Assignee must belong to the task department');
    }
  }
}
