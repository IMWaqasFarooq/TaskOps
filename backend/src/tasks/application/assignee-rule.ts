import { InvalidTaskError } from '../domain/task.errors.js';
import type { MemberDirectory } from '../domain/task.repository.js';

export async function assertAssigneeIn(members: MemberDirectory, department: string, assigneeId?: string | null) {
  if (!assigneeId) return;
  if ((await members.departmentOf(assigneeId)) !== department) {
    throw new InvalidTaskError('Assignee must belong to the task department');
  }
}
