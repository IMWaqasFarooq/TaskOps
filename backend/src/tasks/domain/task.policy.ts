import { Role, type Actor } from '../../shared/actor.js';
import type { Task, TaskChanges, TaskScope } from './task.js';

type TaskAccess = Pick<Task, 'department' | 'assigneeId' | 'createdById'>;

const isAdmin = (actor: Actor) => actor.roles.includes(Role.Admin);
const isManagerOf = (actor: Actor, department: string) =>
  actor.roles.includes(Role.Manager) && actor.department === department;

export function visibleScope(actor: Actor): TaskScope {
  if (isAdmin(actor)) return { kind: 'all' };
  if (actor.roles.includes(Role.Manager) && actor.department) {
    return { kind: 'department', department: actor.department };
  }
  return { kind: 'involving', userId: actor.id };
}

export function canRead(actor: Actor, task: TaskAccess): boolean {
  return (
    isAdmin(actor) ||
    isManagerOf(actor, task.department) ||
    task.assigneeId === actor.id ||
    task.createdById === actor.id
  );
}

export function canCreate(actor: Actor, department: string): boolean {
  return isAdmin(actor) || actor.department === department;
}

export function canUpdate(actor: Actor, task: TaskAccess, changes: TaskChanges): boolean {
  if (isAdmin(actor) || isManagerOf(actor, task.department)) return true;
  const fields = Object.keys(changes).filter((key) => changes[key as keyof TaskChanges] !== undefined);
  return task.assigneeId === actor.id && fields.every((field) => field === 'status');
}

export function canDelete(actor: Actor, task: TaskAccess): boolean {
  return isAdmin(actor) || isManagerOf(actor, task.department);
}
