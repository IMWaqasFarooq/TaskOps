import 'package:dio/dio.dart';

import '../../../../core/error/result.dart';
import '../../../../core/network/dio_failure.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/repositories/assistant_repository.dart';
import '../datasources/assistant_remote_data_source.dart';

class AssistantRepositoryImpl implements AssistantRepository {
  const AssistantRepositoryImpl(this._remote);
  final AssistantRemoteDataSource _remote;

  @override
  Future<Result<String>> reply(List<ChatMessage> conversation) async {
    try {
      return Ok(await _remote.reply(conversation));
    } on DioException catch (e) {
      return Err(failureFromDio(e));
    }
  }
}
