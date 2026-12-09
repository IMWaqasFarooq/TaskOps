import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskops/core/error/failure.dart';
import 'package:taskops/core/error/result.dart';
import 'package:taskops/features/assistant/domain/entities/chat_message.dart';
import 'package:taskops/features/assistant/domain/usecases/ask_assistant.dart';
import 'package:taskops/features/assistant/presentation/cubit/assistant_cubit.dart';

class MockAskAssistant extends Mock implements AskAssistant {}

void main() {
  late MockAskAssistant ask;

  setUp(() => ask = MockAskAssistant());

  const question = ChatMessage.user("What's assigned to me?");
  const answer = ChatMessage.assistant('You have 2 tasks.');

  blocTest<AssistantCubit, AssistantState>(
    'shows the question, a typing state, then the reply',
    setUp: () => when(() => ask(any())).thenAnswer((_) async => Ok(answer.text)),
    build: () => AssistantCubit(askAssistant: ask),
    act: (cubit) => cubit.send("  What's assigned to me?  "),
    expect: () => const [
      AssistantState(messages: [question], sending: true),
      AssistantState(messages: [question, answer]),
    ],
  );

  blocTest<AssistantCubit, AssistantState>(
    'keeps the question and offers a retry when the request fails',
    setUp: () {
      var calls = 0;
      when(() => ask(any())).thenAnswer(
        (_) async => calls++ == 0 ? const Err(NetworkFailure()) : Ok(answer.text),
      );
    },
    build: () => AssistantCubit(askAssistant: ask),
    act: (cubit) async {
      await cubit.send(question.text);
      expect(cubit.state.canRetry, isTrue);
      await cubit.retry();
    },
    expect: () => const [
      AssistantState(messages: [question], sending: true),
      AssistantState(messages: [question], error: 'No connection to the server'),
      AssistantState(messages: [question], sending: true),
      AssistantState(messages: [question, answer]),
    ],
  );

  blocTest<AssistantCubit, AssistantState>(
    'replaces a failed question when a new one is sent',
    setUp: () => when(() => ask(any())).thenAnswer((_) async => Ok(answer.text)),
    seed: () => const AssistantState(messages: [ChatMessage.user('typo')], error: 'Request failed'),
    build: () => AssistantCubit(askAssistant: ask),
    act: (cubit) => cubit.send(question.text),
    verify: (cubit) => expect(cubit.state.messages, const [question, answer]),
  );

  blocTest<AssistantCubit, AssistantState>(
    'ignores blank input',
    build: () => AssistantCubit(askAssistant: ask),
    act: (cubit) => cubit.send('   '),
    expect: () => const <AssistantState>[],
  );
}
