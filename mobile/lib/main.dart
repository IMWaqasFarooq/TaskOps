import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/network/auth_interceptor.dart';
import 'features/assistant/data/datasources/assistant_remote_data_source.dart';
import 'features/assistant/data/repositories/assistant_repository_impl.dart';
import 'features/assistant/domain/usecases/ask_assistant.dart';
import 'features/auth/data/datasources/token_store.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/domain/usecases/login.dart';
import 'features/auth/domain/usecases/logout.dart';
import 'features/auth/domain/usecases/restore_session.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/tasks/data/datasources/tasks_local_data_source.dart';
import 'features/tasks/data/datasources/tasks_remote_data_source.dart';
import 'features/tasks/data/repositories/tasks_repository_impl.dart';
import 'features/tasks/domain/usecases/clear_task_cache.dart';
import 'features/tasks/domain/usecases/create_task.dart';
import 'features/tasks/domain/usecases/get_assignees.dart';
import 'features/tasks/domain/usecases/get_profile.dart';
import 'features/tasks/domain/usecases/get_tasks.dart';
import 'features/tasks/domain/usecases/update_task_status.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final cache = await Hive.openBox<String>('cache');

  final config = AppConfig.fromEnvironment();
  final auth = AuthRepositoryImpl(config: config, store: SecureTokenStore());
  final authCubit = AuthCubit(
    restoreSession: RestoreSession(auth),
    login: Login(auth),
    logout: Logout(auth),
  );

  final dio = Dio(BaseOptions(
    baseUrl: config.apiBaseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
  ));
  dio.interceptors.add(AuthInterceptor(tokens: auth, dio: dio, onSessionExpired: authCubit.sessionExpired));

  final tasks = TasksRepositoryImpl(
    remote: TasksRemoteDataSource(dio),
    local: TasksLocalDataSource(cache),
  );

  final assistant = AssistantRepositoryImpl(AssistantRemoteDataSource(dio));

  await authCubit.restore();

  runApp(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: GetProfile(tasks)),
        RepositoryProvider.value(value: GetTasks(tasks)),
        RepositoryProvider.value(value: UpdateTaskStatus(tasks)),
        RepositoryProvider.value(value: CreateTask(tasks)),
        RepositoryProvider.value(value: GetAssignees(tasks)),
        RepositoryProvider.value(value: ClearTaskCache(tasks)),
        RepositoryProvider.value(value: AskAssistant(assistant)),
      ],
      child: BlocProvider.value(value: authCubit, child: const TaskOpsApp()),
    ),
  );
}
