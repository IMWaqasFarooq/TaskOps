import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskops/core/error/failure.dart';
import 'package:taskops/core/error/result.dart';
import 'package:taskops/features/tasks/domain/entities/task.dart';
import 'package:taskops/features/tasks/domain/repositories/tasks_repository.dart';
import 'package:taskops/features/tasks/domain/usecases/create_task.dart';

class MockTasksRepository extends Mock implements TasksRepository {}

void main() {
  late MockTasksRepository repository;
  late CreateTask createTask;

  setUpAll(() => registerFallbackValue(const NewTask(title: 'x', priority: TaskPriority.low)));

  setUp(() {
    repository = MockTasksRepository();
    createTask = CreateTask(repository);
  });

  test('rejects short titles without calling the API', () async {
    final result = await createTask(const NewTask(title: '  ab ', priority: TaskPriority.low));

    expect(result, isA<Err<Task>>().having((e) => e.failure, 'failure', isA<ValidationFailure>()));
    verifyNever(() => repository.create(any()));
  });

  test('passes valid tasks to the repository', () async {
    const task = Task(id: 't1', title: 'Inspect slab', status: TaskStatus.todo, priority: TaskPriority.high, department: 'eng');
    when(() => repository.create(any())).thenAnswer((_) async => const Ok(task));

    final result = await createTask(const NewTask(title: 'Inspect slab', priority: TaskPriority.high));

    expect(result, isA<Ok<Task>>().having((o) => o.value, 'value', task));
  });
}
