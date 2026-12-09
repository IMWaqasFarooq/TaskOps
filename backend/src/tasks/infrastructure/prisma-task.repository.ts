import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service.js';
import type { NewTask, Task, TaskChanges, TaskPage, TaskQuery } from '../domain/task.js';
import { MemberDirectory, TaskRepository } from '../domain/task.repository.js';
import { scopeToWhere, toDomain } from './task.mapper.js';

@Injectable()
export class PrismaTaskRepository extends TaskRepository {
  constructor(private readonly prisma: PrismaService) {
    super();
  }

  async findActive(id: string): Promise<Task | null> {
    const row = await this.prisma.task.findFirst({ where: { id, deletedAt: null } });
    return row && toDomain(row);
  }

  async list({ scope, status, cursor, limit }: TaskQuery): Promise<TaskPage> {
    const rows = await this.prisma.task.findMany({
      where: { ...scopeToWhere(scope), deletedAt: null, status },
      orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
      take: limit + 1,
      ...(cursor ? { cursor: { id: cursor }, skip: 1 } : {}),
    });
    const hasMore = rows.length > limit;
    const items = (hasMore ? rows.slice(0, limit) : rows).map(toDomain);
    return { items, nextCursor: hasMore ? items[items.length - 1].id : null };
  }

  async create(task: NewTask): Promise<Task> {
    return toDomain(await this.prisma.task.create({ data: task }));
  }

  async update(id: string, changes: TaskChanges): Promise<Task> {
    return toDomain(await this.prisma.task.update({ where: { id }, data: changes }));
  }

  async softDelete(id: string): Promise<void> {
    await this.prisma.task.update({ where: { id }, data: { deletedAt: new Date() } });
  }
}

@Injectable()
export class PrismaMemberDirectory extends MemberDirectory {
  constructor(private readonly prisma: PrismaService) {
    super();
  }

  async departmentOf(userId: string): Promise<string | null> {
    const user = await this.prisma.user.findUnique({ where: { id: userId }, select: { department: true } });
    return user?.department ?? null;
  }
}
