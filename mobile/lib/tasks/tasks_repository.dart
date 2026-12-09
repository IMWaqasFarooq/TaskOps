import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:hive_ce/hive.dart';

import 'task.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.offline = false});
  final String message;
  final bool offline;

  factory ApiException.from(DioException e) {
    final body = e.response?.data;
    final message = body is Map ? body['message'] : null;
    if (e.response == null) {
      return const ApiException('No connection to the server', offline: true);
    }
    return ApiException(message is List ? message.join('\n') : '${message ?? 'Request failed'}');
  }

  @override
  String toString() => message;
}

class TaskPage {
  const TaskPage({required this.tasks, required this.fromCache});
  final List<Task> tasks;
  final bool fromCache;
}

class TasksRepository {
  TasksRepository({required this._dio, required this._cache});

  final Dio _dio;
  final Box<String> _cache;

  static const _tasksKey = 'tasks';
  static const _profileKey = 'profile';

  Future<Profile> me() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/me');
      await _cache.put(_profileKey, jsonEncode(response.data));
      return Profile.fromJson(response.data!);
    } on DioException catch (e) {
      final cached = _cache.get(_profileKey);
      if (cached != null && e.response == null) {
        return Profile.fromJson(jsonDecode(cached) as Map<String, dynamic>);
      }
      throw ApiException.from(e);
    }
  }

  Future<TaskPage> tasks() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/tasks', queryParameters: {'limit': 100});
      final items = (response.data!['items'] as List).cast<Map<String, dynamic>>();
      await _cache.put(_tasksKey, jsonEncode(items));
      return TaskPage(tasks: items.map(Task.fromJson).toList(), fromCache: false);
    } on DioException catch (e) {
      final cached = _cache.get(_tasksKey);
      if (cached == null || e.response != null) throw ApiException.from(e);
      final items = (jsonDecode(cached) as List).cast<Map<String, dynamic>>();
      return TaskPage(tasks: items.map(Task.fromJson).toList(), fromCache: true);
    }
  }

  Future<Task> updateStatus(String id, TaskStatus status) =>
      _send(() => _dio.patch<Map<String, dynamic>>('/tasks/$id', data: {'status': status.value}));

  Future<Task> create({
    required String title,
    String? description,
    required TaskPriority priority,
    String? assigneeId,
  }) =>
      _send(() => _dio.post<Map<String, dynamic>>('/tasks', data: {
            'title': title,
            if (description != null && description.isNotEmpty) 'description': description,
            'priority': priority.value,
            'assigneeId': ?assigneeId,
          }));

  Future<List<Assignee>> assignees() async {
    try {
      final response = await _dio.get<List<dynamic>>('/users');
      return response.data!.cast<Map<String, dynamic>>().map(Assignee.fromJson).toList();
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> clearCache() => _cache.clear();

  Future<Task> _send(Future<Response<Map<String, dynamic>>> Function() request) async {
    try {
      return Task.fromJson((await request()).data!);
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }
}
