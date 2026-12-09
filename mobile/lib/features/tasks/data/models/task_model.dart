import '../../domain/entities/profile.dart';
import '../../domain/entities/task.dart';

const _statusCodes = {TaskStatus.todo: 'TODO', TaskStatus.inProgress: 'IN_PROGRESS', TaskStatus.done: 'DONE'};
const _priorityCodes = {TaskPriority.low: 'LOW', TaskPriority.medium: 'MEDIUM', TaskPriority.high: 'HIGH'};

T _decode<T>(Map<T, String> codes, Object? value, T fallback) =>
    codes.entries.firstWhere((e) => e.value == value, orElse: () => MapEntry(fallback, '')).key;

extension TaskStatusCode on TaskStatus {
  String get code => _statusCodes[this]!;
}

extension TaskPriorityCode on TaskPriority {
  String get code => _priorityCodes[this]!;
}

class TaskModel {
  static Task fromJson(Map<String, dynamic> json) => Task(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String?,
        status: _decode(_statusCodes, json['status'], TaskStatus.todo),
        priority: _decode(_priorityCodes, json['priority'], TaskPriority.medium),
        department: json['department'] as String,
        assigneeId: json['assigneeId'] as String?,
        dueDate: json['dueDate'] == null ? null : DateTime.parse(json['dueDate'] as String),
      );
}

class ProfileModel {
  static Profile fromJson(Map<String, dynamic> json) => Profile(
        id: json['id'] as String,
        name: (json['name'] ?? json['email'] ?? 'User') as String,
        roles: (json['roles'] as List).cast<String>(),
        department: json['department'] as String?,
      );

  static Assignee assigneeFromJson(Map<String, dynamic> json) =>
      Assignee(id: json['id'] as String, name: (json['name'] ?? json['email'] ?? '-') as String);
}
