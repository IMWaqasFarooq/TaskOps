export enum TaskStatus {
  Todo = 'TODO',
  InProgress = 'IN_PROGRESS',
  Done = 'DONE',
}

export enum TaskPriority {
  Low = 'LOW',
  Medium = 'MEDIUM',
  High = 'HIGH',
}

export interface Task {
  id: string;
  title: string;
  description: string | null;
  status: TaskStatus;
  priority: TaskPriority;
  department: string;
  dueDate: Date | null;
  createdById: string;
  assigneeId: string | null;
  createdAt: Date;
  updatedAt: Date;
}

export interface NewTask {
  title: string;
  description?: string;
  priority?: TaskPriority;
  department: string;
  dueDate?: Date;
  assigneeId?: string;
  createdById: string;
}

export type TaskChanges = Partial<
  Pick<Task, 'title' | 'description' | 'status' | 'priority' | 'dueDate' | 'assigneeId'>
>;

export type TaskScope =
  | { kind: 'all' }
  | { kind: 'department'; department: string }
  | { kind: 'involving'; userId: string };

export interface TaskQuery {
  scope: TaskScope;
  status?: TaskStatus;
  cursor?: string;
  limit: number;
}

export interface TaskPage {
  items: Task[];
  nextCursor: string | null;
}
