import type { Prisma, Task } from '@prisma/client';
import { Role, type AuthUser } from '../auth/auth-user.js';

type TaskScope = Pick<Task, 'department' | 'assigneeId' | 'createdById'>;
export type TaskChange = Partial<Pick<Task, 'title' | 'description' | 'status' | 'priority' | 'dueDate' | 'assigneeId'>>;

const isAdmin = (user: AuthUser) => user.roles.includes(Role.Admin);
const isManagerOf = (user: AuthUser, department: string) =>
  user.roles.includes(Role.Manager) && user.department === department;

export function listScope(user: AuthUser): Prisma.TaskWhereInput {
  if (isAdmin(user)) return {};
  if (user.roles.includes(Role.Manager) && user.department) return { department: user.department };
  return { OR: [{ assigneeId: user.id }, { createdById: user.id }] };
}

export function canRead(user: AuthUser, task: TaskScope): boolean {
  return (
    isAdmin(user) ||
    isManagerOf(user, task.department) ||
    task.assigneeId === user.id ||
    task.createdById === user.id
  );
}

export function canCreate(user: AuthUser, department: string): boolean {
  return isAdmin(user) || user.department === department;
}

export function canUpdate(user: AuthUser, task: TaskScope, change: TaskChange): boolean {
  if (isAdmin(user) || isManagerOf(user, task.department)) return true;
  const fields = Object.keys(change).filter((key) => change[key as keyof TaskChange] !== undefined);
  return task.assigneeId === user.id && fields.every((field) => field === 'status');
}

export function canDelete(user: AuthUser, task: TaskScope): boolean {
  return isAdmin(user) || isManagerOf(user, task.department);
}
