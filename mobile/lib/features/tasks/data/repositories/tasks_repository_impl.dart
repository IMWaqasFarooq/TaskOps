import 'package:dio/dio.dart';

import '../../../../core/error/result.dart';
import '../../../../core/network/dio_failure.dart';
import '../../domain/entities/profile.dart';
import '../../domain/entities/task.dart';
import '../../domain/repositories/tasks_repository.dart';
import '../datasources/tasks_local_data_source.dart';
import '../datasources/tasks_remote_data_source.dart';
import '../models/task_model.dart';

class TasksRepositoryImpl implements TasksRepository {
  const TasksRepositoryImpl({required this._remote, required this._local});

  final TasksRemoteDataSource _remote;
  final TasksLocalDataSource _local;

  @override
  Future<Result<Profile>> profile() async {
    try {
      final json = await _remote.me();
      await _local.saveProfile(json);
      return Ok(ProfileModel.fromJson(json));
    } on DioException catch (e) {
      final cached = _local.profile();
      if (cached != null && e.response == null) return Ok(ProfileModel.fromJson(cached));
      return Err(failureFromDio(e));
    }
  }

  @override
  Future<Result<TaskList>> tasks() async {
    try {
      final items = await _remote.tasks();
      await _local.saveTasks(items);
      return Ok(TaskList(tasks: items.map(TaskModel.fromJson).toList(), isStale: false));
    } on DioException catch (e) {
      final cached = _local.tasks();
      if (cached == null || e.response != null) return Err(failureFromDio(e));
      return Ok(TaskList(tasks: cached.map(TaskModel.fromJson).toList(), isStale: true));
    }
  }

  @override
  Future<Result<Task>> updateStatus(String id, TaskStatus status) =>
      _guard(() async => TaskModel.fromJson(await _remote.updateStatus(id, status)));

  @override
  Future<Result<Task>> create(NewTask task) => _guard(() async => TaskModel.fromJson(await _remote.create(task)));

  @override
  Future<Result<List<Assignee>>> assignees() =>
      _guard(() async => (await _remote.users()).map(ProfileModel.assigneeFromJson).toList());

  @override
  Future<void> clearCache() => _local.clear();

  Future<Result<T>> _guard<T>(Future<T> Function() request) async {
    try {
      return Ok(await request());
    } on DioException catch (e) {
      return Err(failureFromDio(e));
    }
  }
}
