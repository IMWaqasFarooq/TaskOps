import 'package:dio/dio.dart';

import '../../domain/entities/task.dart';
import '../../domain/repositories/tasks_repository.dart';
import '../models/task_model.dart';

class TasksRemoteDataSource {
  const TasksRemoteDataSource(this._dio);
  final Dio _dio;

  Future<Map<String, dynamic>> me() async => (await _dio.get<Map<String, dynamic>>('/me')).data!;

  Future<List<Map<String, dynamic>>> tasks() async {
    final response = await _dio.get<Map<String, dynamic>>('/tasks', queryParameters: {'limit': 100});
    return (response.data!['items'] as List).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> updateStatus(String id, TaskStatus status) async =>
      (await _dio.patch<Map<String, dynamic>>('/tasks/$id', data: {'status': status.code})).data!;

  Future<Map<String, dynamic>> create(NewTask task) async => (await _dio.post<Map<String, dynamic>>('/tasks', data: {
        'title': task.title.trim(),
        if (task.description?.trim().isNotEmpty ?? false) 'description': task.description!.trim(),
        'priority': task.priority.code,
        'assigneeId': ?task.assigneeId,
      }))
          .data!;

  Future<List<Map<String, dynamic>>> users() async =>
      (await _dio.get<List<dynamic>>('/users')).data!.cast<Map<String, dynamic>>();
}
