import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskops/core/error/failure.dart';
import 'package:taskops/core/error/result.dart';
import 'package:taskops/features/assistant/data/datasources/assistant_remote_data_source.dart';
import 'package:taskops/features/assistant/data/repositories/assistant_repository_impl.dart';
import 'package:taskops/features/assistant/domain/entities/chat_message.dart';

class RecordingAdapter implements HttpClientAdapter {
  int status = 200;
  Object body = {};
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    last = options;
    return ResponseBody.fromString(jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late RecordingAdapter adapter;
  late AssistantRepositoryImpl repository;

  setUp(() {
    adapter = RecordingAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))..httpClientAdapter = adapter;
    repository = AssistantRepositoryImpl(AssistantRemoteDataSource(dio));
  });

  test('posts the conversation and returns the reply', () async {
    adapter.body = {'reply': 'Done.'};

    final result = await repository.reply(const [
      ChatMessage.user('Hi'),
      ChatMessage.assistant('Hello'),
      ChatMessage.user('Create a task'),
    ]);

    expect((result as Ok<String>).value, 'Done.');
    expect(adapter.last!.path, '/assistant');
    expect(adapter.last!.data, {
      'messages': [
        {'role': 'user', 'content': 'Hi'},
        {'role': 'assistant', 'content': 'Hello'},
        {'role': 'user', 'content': 'Create a task'},
      ],
    });
  });

  test('maps an unavailable assistant to a server failure', () async {
    adapter
      ..status = 503
      ..body = {'message': 'The assistant is not available right now', 'statusCode': 503};

    final result = await repository.reply(const [ChatMessage.user('Hi')]);

    expect(
      (result as Err<String>).failure,
      isA<ServerFailure>()
          .having((f) => f.statusCode, 'statusCode', 503)
          .having((f) => f.message, 'message', 'The assistant is not available right now'),
    );
  });
}
