import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/result.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/usecases/ask_assistant.dart';

part 'assistant_state.dart';

class AssistantCubit extends Cubit<AssistantState> {
  AssistantCubit({required this._askAssistant}) : super(const AssistantState());

  final AskAssistant _askAssistant;

  Future<void> send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || state.sending) return;
    final history = state.canRetry ? state.messages.sublist(0, state.messages.length - 1) : state.messages;
    await _ask([...history, ChatMessage.user(trimmed)]);
  }

  Future<void> retry() async {
    if (state.canRetry) await _ask(state.messages);
  }

  Future<void> _ask(List<ChatMessage> messages) async {
    emit(AssistantState(messages: messages, sending: true));
    switch (await _askAssistant(messages)) {
      case Ok(:final value):
        emit(AssistantState(messages: [...messages, ChatMessage.assistant(value)]));
      case Err(:final failure):
        emit(AssistantState(messages: messages, error: failure.message));
    }
  }
}
