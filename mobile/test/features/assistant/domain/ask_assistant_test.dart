import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskops/core/error/failure.dart';
import 'package:taskops/core/error/result.dart';
import 'package:taskops/features/assistant/domain/entities/chat_message.dart';
import 'package:taskops/features/assistant/domain/repositories/assistant_repository.dart';
import 'package:taskops/features/assistant/domain/usecases/ask_assistant.dart';

class MockAssistantRepository extends Mock implements AssistantRepository {}

void main() {
  late MockAssistantRepository repository;
  late AskAssistant ask;

  setUp(() {
    repository = MockAssistantRepository();
    ask = AskAssistant(repository);
    when(() => repository.reply(any())).thenAnswer((_) async => const Ok('ok'));
  });

  test('rejects a conversation that does not end with a user message', () async {
    final result = await ask(const [ChatMessage.user('Hi'), ChatMessage.assistant('Hello')]);

    expect(result, isA<Err<String>>().having((e) => e.failure, 'failure', isA<ValidationFailure>()));
    verifyNever(() => repository.reply(any()));
  });

  test('rejects blank and oversized messages', () async {
    expect(await ask(const [ChatMessage.user('   ')]), isA<Err<String>>());
    expect(await ask([ChatMessage.user('x' * (AskAssistant.maxLength + 1))]), isA<Err<String>>());
  });

  test('sends only recent history, starting with a user message', () async {
    final conversation = [
      for (var i = 0; i < 15; i++) ...[ChatMessage.user('q$i'), ChatMessage.assistant('a$i')],
      const ChatMessage.user('latest'),
    ];

    await ask(conversation);

    final sent = verify(() => repository.reply(captureAny())).captured.single as List<ChatMessage>;
    expect(sent.length, lessThanOrEqualTo(AskAssistant.maxHistory));
    expect(sent.first.isUser, isTrue);
    expect(sent.last, const ChatMessage.user('latest'));
  });
}
