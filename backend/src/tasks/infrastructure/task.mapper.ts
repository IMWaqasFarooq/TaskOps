import type { Prisma, Task as TaskRow } from '@prisma/client';
import type { Task, TaskPriority, TaskScope, TaskStatus } from '../domain/task.js';

export function toDomain(row: TaskRow): Task {
  return {
    id: row.id,
    title: row.title,
    description: row.description,
    status: row.status as TaskStatus,
    priority: row.priority as TaskPriority,
    department: row.department,
    dueDate: row.dueDate,
    createdById: row.createdById,
    assigneeId: row.assigneeId,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  };
}

export function scopeToWhere(scope: TaskScope): Prisma.TaskWhereInput {
  switch (scope.kind) {
    case 'all':
      return {};
    case 'department':
      return { department: scope.department };
    case 'involving':
      return { OR: [{ assigneeId: scope.userId }, { createdById: scope.userId }] };
  }
}
