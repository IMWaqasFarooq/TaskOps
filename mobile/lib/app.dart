import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/tasks/presentation/cubit/tasks_cubit.dart';
import 'features/tasks/presentation/pages/tasks_page.dart';

class TaskOpsApp extends StatelessWidget {
  const TaskOpsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TaskOps',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF2457C5), useMaterial3: true),
      home: BlocBuilder<AuthCubit, AuthState>(
        buildWhen: (prev, next) => prev.status != next.status,
        builder: (context, state) => switch (state.status) {
          AuthStatus.unknown => const Scaffold(body: Center(child: CircularProgressIndicator())),
          AuthStatus.signedIn => BlocProvider(
              create: (context) => TasksCubit(
                getProfile: context.read(),
                getTasks: context.read(),
                updateTaskStatus: context.read(),
                createTask: context.read(),
              )..load(),
              child: const TasksPage(),
            ),
          _ => const LoginPage(),
        },
      ),
    );
  }
}
