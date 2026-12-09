import '../../../../core/error/result.dart';
import '../entities/chat_message.dart';

abstract interface class AssistantRepository {
  Future<Result<String>> reply(List<ChatMessage> conversation);
}
