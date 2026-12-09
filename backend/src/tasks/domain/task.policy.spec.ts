import { Role, type Actor } from '../../shared/actor.js';
import { TaskStatus } from './task.js';
import { canCreate, canDelete, canRead, canUpdate, visibleScope } from './task.policy.js';

const user = (id: string, roles: Role[], department: string | null): Actor => ({ id, roles, department });

const admin = user('admin', [Role.Admin], 'engineering');
const engManager = user('bob', [Role.Manager], 'engineering');
const carol = user('carol', [Role.Member], 'engineering');
const dave = user('dave', [Role.Member], 'operations');

const engTask = { department: 'engineering', assigneeId: 'carol', createdById: 'bob' };
const opsTask = { department: 'operations', assigneeId: 'dave', createdById: 'dave' };

describe('task policy', () => {
  describe('visibleScope', () => {
    it('gives admins everything', () => expect(visibleScope(admin)).toEqual({ kind: 'all' }));
    it('limits managers to their department', () =>
      expect(visibleScope(engManager)).toEqual({ kind: 'department', department: 'engineering' }));
    it('limits members to tasks assigned to or created by them', () =>
      expect(visibleScope(carol)).toEqual({ kind: 'involving', userId: 'carol' }));
  });

  describe('canRead', () => {
    it('lets a manager read tasks in their department only', () => {
      expect(canRead(engManager, engTask)).toBe(true);
      expect(canRead(engManager, opsTask)).toBe(false);
    });
    it('lets the assignee read their task', () => expect(canRead(carol, engTask)).toBe(true));
    it('hides other members tasks', () => expect(canRead(dave, engTask)).toBe(false));
  });

  describe('canCreate', () => {
    it('restricts non-admins to their own department', () => {
      expect(canCreate(carol, 'engineering')).toBe(true);
      expect(canCreate(carol, 'operations')).toBe(false);
      expect(canCreate(admin, 'operations')).toBe(true);
    });
  });

  describe('canUpdate', () => {
    it('lets the assignee change only the status', () => {
      expect(canUpdate(carol, engTask, { status: TaskStatus.Done })).toBe(true);
      expect(canUpdate(carol, engTask, { status: TaskStatus.Done, title: 'renamed' })).toBe(false);
    });
    it('treats undefined fields as unchanged', () =>
      expect(canUpdate(carol, engTask, { status: TaskStatus.InProgress, dueDate: undefined })).toBe(true));
    it('blocks members on tasks not assigned to them', () =>
      expect(canUpdate(dave, engTask, { status: TaskStatus.Done })).toBe(false));
    it('lets a manager edit any field in their department, not others', () => {
      expect(canUpdate(engManager, engTask, { title: 'x', assigneeId: null })).toBe(true);
      expect(canUpdate(engManager, opsTask, { title: 'x' })).toBe(false);
    });
  });

  describe('canDelete', () => {
    it('allows admins and same-department managers only', () => {
      expect(canDelete(admin, opsTask)).toBe(true);
      expect(canDelete(engManager, engTask)).toBe(true);
      expect(canDelete(engManager, opsTask)).toBe(false);
      expect(canDelete(carol, engTask)).toBe(false);
    });
  });
});
