import 'package:dio/dio.dart';

import '../../domain/entities/chat_message.dart';

class AssistantRemoteDataSource {
  const AssistantRemoteDataSource(this._dio);
  final Dio _dio;

  Future<String> reply(List<ChatMessage> conversation) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/assistant',
      data: {
        'messages': [
          for (final message in conversation) {'role': message.role.name, 'content': message.text},
        ],
      },
      options: Options(receiveTimeout: const Duration(minutes: 2)),
    );
    return response.data!['reply'] as String;
  }
}
