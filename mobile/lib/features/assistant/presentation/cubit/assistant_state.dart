part of 'assistant_cubit.dart';

class AssistantState extends Equatable {
  const AssistantState({this.messages = const [], this.sending = false, this.error});

  final List<ChatMessage> messages;
  final bool sending;
  final String? error;

  bool get canRetry => error != null && !sending && messages.isNotEmpty && messages.last.isUser;

  @override
  List<Object?> get props => [messages, sending, error];
}
