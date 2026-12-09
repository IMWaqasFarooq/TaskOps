import 'package:equatable/equatable.dart';

enum TaskStatus {
  todo('To do'),
  inProgress('In progress'),
  done('Done');

  const TaskStatus(this.label);
  final String label;
}

enum TaskPriority { low, medium, high }

class Task extends Equatable {
  const Task({
    required this.id,
    required this.title,
    required this.status,
    required this.priority,
    required this.department,
    this.description,
    this.assigneeId,
    this.dueDate,
  });

  final String id;
  final String title;
  final String? description;
  final TaskStatus status;
  final TaskPriority priority;
  final String department;
  final String? assigneeId;
  final DateTime? dueDate;

  Task copyWith({TaskStatus? status}) => Task(
        id: id,
        title: title,
        description: description,
        status: status ?? this.status,
        priority: priority,
        department: department,
        assigneeId: assigneeId,
        dueDate: dueDate,
      );

  @override
  List<Object?> get props => [id, title, description, status, priority, department, assigneeId, dueDate];
}

class TaskList extends Equatable {
  const TaskList({required this.tasks, required this.isStale});

  final List<Task> tasks;
  final bool isStale;

  @override
  List<Object?> get props => [tasks, isStale];
}
