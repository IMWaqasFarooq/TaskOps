import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:taskops/core/error/failure.dart';
import 'package:taskops/core/error/result.dart';
import 'package:taskops/features/tasks/data/datasources/tasks_local_data_source.dart';
import 'package:taskops/features/tasks/data/datasources/tasks_remote_data_source.dart';
import 'package:taskops/features/tasks/data/repositories/tasks_repository_impl.dart';
import 'package:taskops/features/tasks/domain/entities/task.dart';
import 'package:taskops/features/tasks/domain/repositories/tasks_repository.dart';

class FakeAdapter implements HttpClientAdapter {
  bool online = true;
  int status = 200;
  Object body = {};

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    if (!online) {
      throw DioException.connectionError(requestOptions: options, reason: 'offline');
    }
    return ResponseBody.fromString(jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

const taskJson = {
  'id': 't1',
  'title': 'Inspect slab',
  'description': null,
  'status': 'IN_PROGRESS',
  'priority': 'HIGH',
  'department': 'engineering',
  'assigneeId': 'u1',
  'dueDate': '2026-12-20T00:00:00.000Z',
};

void main() {
  late Directory dir;
  late Box<String> box;
  late FakeAdapter adapter;
  late TasksRepositoryImpl repository;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('taskops_test');
    Hive.init(dir.path);
    box = await Hive.openBox<String>('cache');
    adapter = FakeAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'http://api'))..httpClientAdapter = adapter;
    repository = TasksRepositoryImpl(remote: TasksRemoteDataSource(dio), local: TasksLocalDataSource(box));
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  T ok<T>(Result<T> result) => (result as Ok<T>).value;
  Failure err<T>(Result<T> result) => (result as Err<T>).failure;

  test('parses tasks and serves them from cache when offline', () async {
    adapter.body = {'items': [taskJson], 'nextCursor': null};
    final online = ok(await repository.tasks());
    expect(online.isStale, isFalse);
    expect(online.tasks.single.status, TaskStatus.inProgress);
    expect(online.tasks.single.dueDate, DateTime.utc(2026, 12, 20));

    adapter.online = false;
    final offline = ok(await repository.tasks());
    expect(offline.isStale, isTrue);
    expect(offline.tasks, online.tasks);
  });

  test('offline with an empty cache is a network failure', () async {
    adapter.online = false;
    expect(err(await repository.tasks()), isA<NetworkFailure>());
  });

  test('server errors are not hidden behind the cache', () async {
    adapter.body = {'items': [taskJson], 'nextCursor': null};
    await repository.tasks();

    adapter
      ..status = 403
      ..body = {'message': 'Insufficient role', 'statusCode': 403};
    expect(
      err(await repository.tasks()),
      isA<ServerFailure>().having((f) => f.message, 'message', 'Insufficient role').having((f) => f.statusCode, 'status', 403),
    );
  });

  test('joins validation messages from the API', () async {
    adapter
      ..status = 400
      ..body = {
        'message': ['title must be longer than or equal to 3 characters', 'priority must be one of the following values'],
      };
    final failure = err(await repository.create(const NewTask(title: 'abc', priority: TaskPriority.low)));
    expect(failure.message, contains('\n'));
  });
}
