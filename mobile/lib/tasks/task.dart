import 'package:equatable/equatable.dart';

enum TaskStatus {
  todo('TODO', 'To do'),
  inProgress('IN_PROGRESS', 'In progress'),
  done('DONE', 'Done');

  const TaskStatus(this.value, this.label);
  final String value;
  final String label;

  static TaskStatus parse(String value) => values.firstWhere((s) => s.value == value, orElse: () => todo);
}

enum TaskPriority {
  low('LOW'),
  medium('MEDIUM'),
  high('HIGH');

  const TaskPriority(this.value);
  final String value;

  static TaskPriority parse(String value) => values.firstWhere((p) => p.value == value, orElse: () => medium);
}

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

  factory Task.fromJson(Map<String, dynamic> json) => Task(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String?,
        status: TaskStatus.parse(json['status'] as String),
        priority: TaskPriority.parse(json['priority'] as String),
        department: json['department'] as String,
        assigneeId: json['assigneeId'] as String?,
        dueDate: json['dueDate'] == null ? null : DateTime.parse(json['dueDate'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'status': status.value,
        'priority': priority.value,
        'department': department,
        'assigneeId': assigneeId,
        'dueDate': dueDate?.toIso8601String(),
      };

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

class Profile extends Equatable {
  const Profile({required this.id, required this.name, required this.roles, this.department});

  final String id;
  final String name;
  final List<String> roles;
  final String? department;

  bool get canManage => roles.contains('admin') || roles.contains('manager');

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
        id: json['id'] as String,
        name: (json['name'] ?? json['email'] ?? 'User') as String,
        roles: (json['roles'] as List).cast<String>(),
        department: json['department'] as String?,
      );

  @override
  List<Object?> get props => [id, name, roles, department];
}

class Assignee extends Equatable {
  const Assignee({required this.id, required this.name});

  final String id;
  final String name;

  factory Assignee.fromJson(Map<String, dynamic> json) =>
      Assignee(id: json['id'] as String, name: (json['name'] ?? json['email'] ?? '-') as String);

  @override
  List<Object?> get props => [id, name];
}
