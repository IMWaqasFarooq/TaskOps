import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'auth/auth_cubit.dart';
import 'auth/login_page.dart';
import 'tasks/tasks_cubit.dart';
import 'tasks/tasks_page.dart';
import 'tasks/tasks_repository.dart';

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
              create: (_) => TasksCubit(context.read<TasksRepository>())..load(),
              child: const TasksPage(),
            ),
          _ => const LoginPage(),
        },
      ),
    );
  }
}
