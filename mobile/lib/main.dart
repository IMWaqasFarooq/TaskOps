import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import 'app.dart';
import 'auth/auth_cubit.dart';
import 'auth/auth_repository.dart';
import 'auth/token_store.dart';
import 'core/auth_interceptor.dart';
import 'core/config.dart';
import 'tasks/tasks_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final cache = await Hive.openBox<String>('cache');

  final config = AppConfig.fromEnvironment();
  final auth = AuthRepository(config: config, store: SecureTokenStore());
  final authCubit = AuthCubit(auth);

  final dio = Dio(BaseOptions(
    baseUrl: config.apiBaseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
  ));
  dio.interceptors.add(AuthInterceptor(auth: auth, dio: dio, onSessionExpired: authCubit.sessionExpired));

  await authCubit.restore();

  runApp(
    RepositoryProvider(
      create: (_) => TasksRepository(dio: dio, cache: cache),
      child: BlocProvider.value(value: authCubit, child: const TaskOpsApp()),
    ),
  );
}
