import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:taskops/tasks/task.dart';
import 'package:taskops/tasks/tasks_repository.dart';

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
  late TasksRepository repository;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('taskops_test');
    Hive.init(dir.path);
    box = await Hive.openBox<String>('cache');
    adapter = FakeAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'http://api'))..httpClientAdapter = adapter;
    repository = TasksRepository(dio: dio, cache: box);
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  test('parses tasks and serves them from cache when offline', () async {
    adapter.body = {'items': [taskJson], 'nextCursor': null};
    final online = await repository.tasks();
    expect(online.fromCache, isFalse);
    expect(online.tasks.single.status, TaskStatus.inProgress);
    expect(online.tasks.single.dueDate, DateTime.utc(2026, 12, 20));

    adapter.online = false;
    final offline = await repository.tasks();
    expect(offline.fromCache, isTrue);
    expect(offline.tasks, online.tasks);
  });

  test('offline with an empty cache reports an offline error', () async {
    adapter.online = false;
    await expectLater(
      repository.tasks(),
      throwsA(isA<ApiException>().having((e) => e.offline, 'offline', isTrue)),
    );
  });

  test('server errors are not hidden behind the cache', () async {
    adapter.body = {'items': [taskJson], 'nextCursor': null};
    await repository.tasks();

    adapter
      ..status = 403
      ..body = {'message': 'Insufficient role', 'statusCode': 403};
    await expectLater(
      repository.tasks(),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Insufficient role')),
    );
  });

  test('joins validation messages from the API', () async {
    adapter
      ..status = 400
      ..body = {
        'message': ['title must be longer than or equal to 3 characters', 'priority must be one of the following values'],
      };
    await expectLater(
      repository.create(title: 'ab', priority: TaskPriority.low),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', contains('\n'))),
    );
  });
}
