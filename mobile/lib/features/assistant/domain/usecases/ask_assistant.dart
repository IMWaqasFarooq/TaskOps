import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../entities/chat_message.dart';
import '../repositories/assistant_repository.dart';

class AskAssistant {
  const AskAssistant(this._repository);
  final AssistantRepository _repository;

  static const maxLength = 4000;
  static const maxHistory = 20;

  Future<Result<String>> call(List<ChatMessage> conversation) async {
    if (conversation.isEmpty || !conversation.last.isUser || conversation.last.text.trim().isEmpty) {
      return const Err(ValidationFailure('Type a message first'));
    }
    if (conversation.last.text.length > maxLength) {
      return const Err(ValidationFailure('Message is too long'));
    }
    var recent = conversation.length > maxHistory
        ? conversation.sublist(conversation.length - maxHistory)
        : conversation;
    recent = recent.skipWhile((m) => !m.isUser).toList();
    return _repository.reply(recent);
  }
}
