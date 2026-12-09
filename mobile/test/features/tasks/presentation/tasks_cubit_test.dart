import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskops/core/error/failure.dart';
import 'package:taskops/core/error/result.dart';
import 'package:taskops/features/tasks/domain/entities/profile.dart';
import 'package:taskops/features/tasks/domain/entities/task.dart';
import 'package:taskops/features/tasks/domain/usecases/create_task.dart';
import 'package:taskops/features/tasks/domain/usecases/get_profile.dart';
import 'package:taskops/features/tasks/domain/usecases/get_tasks.dart';
import 'package:taskops/features/tasks/domain/usecases/update_task_status.dart';
import 'package:taskops/features/tasks/presentation/cubit/tasks_cubit.dart';

class MockGetProfile extends Mock implements GetProfile {}

class MockGetTasks extends Mock implements GetTasks {}

class MockUpdateTaskStatus extends Mock implements UpdateTaskStatus {}

class MockCreateTask extends Mock implements CreateTask {}

const profile = Profile(id: 'u1', name: 'Carol Member', roles: ['member'], department: 'engineering');
const task = Task(
  id: 't1',
  title: 'Inspect slab',
  status: TaskStatus.todo,
  priority: TaskPriority.high,
  department: 'engineering',
);

void main() {
  late MockGetProfile getProfile;
  late MockGetTasks getTasks;
  late MockUpdateTaskStatus updateStatus;

  TasksCubit build() => TasksCubit(
        getProfile: getProfile,
        getTasks: getTasks,
        updateTaskStatus: updateStatus,
        createTask: MockCreateTask(),
      );

  setUp(() {
    getProfile = MockGetProfile();
    getTasks = MockGetTasks();
    updateStatus = MockUpdateTaskStatus();
    when(() => getProfile()).thenAnswer((_) async => const Ok(profile));
  });

  blocTest<TasksCubit, TasksState>(
    'loads profile and tasks',
    build: build,
    setUp: () => when(() => getTasks()).thenAnswer((_) async => const Ok(TaskList(tasks: [task], isStale: false))),
    act: (cubit) => cubit.load(),
    expect: () => [const TasksState(status: TasksStatus.ready, profile: profile, tasks: [task])],
  );

  blocTest<TasksCubit, TasksState>(
    'flags cached results as offline',
    build: build,
    setUp: () => when(() => getTasks()).thenAnswer((_) async => const Ok(TaskList(tasks: [task], isStale: true))),
    act: (cubit) => cubit.load(),
    expect: () => [const TasksState(status: TasksStatus.ready, profile: profile, tasks: [task], offline: true)],
  );

  blocTest<TasksCubit, TasksState>(
    'fails when offline with nothing cached',
    build: build,
    setUp: () => when(() => getTasks()).thenAnswer((_) async => const Err(NetworkFailure('No connection'))),
    act: (cubit) => cubit.load(),
    expect: () => [const TasksState(status: TasksStatus.failure, offline: true, error: 'No connection')],
  );

  blocTest<TasksCubit, TasksState>(
    'updates status optimistically',
    build: build,
    seed: () => const TasksState(status: TasksStatus.ready, tasks: [task]),
    setUp: () => when(() => updateStatus(task, TaskStatus.done))
        .thenAnswer((_) async => Ok(task.copyWith(status: TaskStatus.done))),
    act: (cubit) => cubit.changeStatus(task, TaskStatus.done),
    expect: () => [
      TasksState(status: TasksStatus.ready, tasks: [task.copyWith(status: TaskStatus.done)]),
    ],
  );

  blocTest<TasksCubit, TasksState>(
    'rolls back the status when the server refuses',
    build: build,
    seed: () => const TasksState(status: TasksStatus.ready, tasks: [task]),
    setUp: () => when(() => updateStatus(task, TaskStatus.done))
        .thenAnswer((_) async => const Err(ServerFailure('You are not allowed to make this change', statusCode: 403))),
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
