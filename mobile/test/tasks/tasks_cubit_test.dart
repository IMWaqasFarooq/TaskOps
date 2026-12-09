import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskops/tasks/task.dart';
import 'package:taskops/tasks/tasks_cubit.dart';
import 'package:taskops/tasks/tasks_repository.dart';

class MockTasksRepository extends Mock implements TasksRepository {}

const profile = Profile(id: 'u1', name: 'Carol Member', roles: ['member'], department: 'engineering');
const task = Task(
  id: 't1',
  title: 'Inspect slab',
  status: TaskStatus.todo,
  priority: TaskPriority.high,
  department: 'engineering',
);

void main() {
  late MockTasksRepository repository;

  setUp(() {
    repository = MockTasksRepository();
    when(() => repository.me()).thenAnswer((_) async => profile);
  });

  blocTest<TasksCubit, TasksState>(
    'loads profile and tasks',
    build: () => TasksCubit(repository),
    setUp: () => when(() => repository.tasks()).thenAnswer((_) async => const TaskPage(tasks: [task], fromCache: false)),
    act: (cubit) => cubit.load(),
    expect: () => [const TasksState(status: TasksStatus.ready, profile: profile, tasks: [task])],
  );

  blocTest<TasksCubit, TasksState>(
    'flags cached results as offline',
    build: () => TasksCubit(repository),
    setUp: () => when(() => repository.tasks()).thenAnswer((_) async => const TaskPage(tasks: [task], fromCache: true)),
    act: (cubit) => cubit.load(),
    expect: () => [const TasksState(status: TasksStatus.ready, profile: profile, tasks: [task], offline: true)],
  );

  blocTest<TasksCubit, TasksState>(
    'fails when offline with nothing cached',
    build: () => TasksCubit(repository),
    setUp: () => when(() => repository.tasks()).thenThrow(const ApiException('No connection', offline: true)),
    act: (cubit) => cubit.load(),
    expect: () => [const TasksState(status: TasksStatus.failure, offline: true, error: 'No connection')],
  );

  blocTest<TasksCubit, TasksState>(
    'updates status optimistically',
    build: () => TasksCubit(repository),
    seed: () => const TasksState(status: TasksStatus.ready, tasks: [task]),
    setUp: () => when(() => repository.updateStatus('t1', TaskStatus.done))
        .thenAnswer((_) async => task.copyWith(status: TaskStatus.done)),
    act: (cubit) => cubit.changeStatus(task, TaskStatus.done),
    expect: () => [
      TasksState(status: TasksStatus.ready, tasks: [task.copyWith(status: TaskStatus.done)]),
    ],
  );

  blocTest<TasksCubit, TasksState>(
    'rolls back the status when the server refuses',
    build: () => TasksCubit(repository),
    seed: () => const TasksState(status: TasksStatus.ready, tasks: [task]),
    setUp: () => when(() => repository.updateStatus('t1', TaskStatus.done))
        .thenThrow(const ApiException('You are not allowed to make this change')),
    act: (cubit) => cubit.changeStatus(task, TaskStatus.done),
    expect: () => [
      TasksState(status: TasksStatus.ready, tasks: [task.copyWith(status: TaskStatus.done)]),
      const TasksState(status: TasksStatus.ready, tasks: [task], error: 'You are not allowed to make this change'),
    ],
  );

  test('filters visible tasks by status', () {
    final done = task.copyWith(status: TaskStatus.done);
    final state = TasksState(tasks: [task, done], filter: TaskStatus.done);
    expect(state.visible, [done]);
  });
}
