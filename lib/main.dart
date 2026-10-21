import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'core/theme/app_theme.dart';
import 'core/di/injection.dart';
import 'core/update/app_update.dart';
import 'features/splash/presentation/pages/splash_page.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/bloc/auth_event.dart';
import 'features/profile/presentation/bloc/profile_bloc.dart';
import 'features/home/presentation/bloc/home_bloc.dart';
import 'features/tasks/presentation/bloc/tasks_bloc.dart';
import 'features/leaderboard/presentation/bloc/leaderboard_bloc.dart';
import 'features/home/presentation/pages/main_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  await initDependencies();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(
          create:
              (_) =>
                  AuthBloc(authRepository: authRepository)
                    ..add(const AuthCheckRequested()),
        ),
        BlocProvider<ProfileBloc>(
          create: (_) => ProfileBloc(profileRepository: profileRepository),
        ),
        BlocProvider<HomeBloc>(
          create: (_) => HomeBloc(taskRepository: taskRepository),
        ),
        BlocProvider<TasksBloc>(
          create: (_) => TasksBloc(taskRepository: taskRepository),
        ),
        BlocProvider<LeaderboardBloc>(
          create:
              (_) =>
                  LeaderboardBloc(leaderboardRepository: leaderboardRepository),
        ),
        BlocProvider<AppUpdateBloc>(
          create:
              (_) => AppUpdateBloc(
                updateService: appUpdateService,
                policy: appUpdatePolicy,
              ),
        ),
      ],
      child: MaterialApp(
        title: 'Hygen Technician',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        navigatorKey: navigatorKey,
        builder: (context, child) {
          return AppUpdateListener(
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: const SplashPage(),
        routes: {
          '/login': (context) => const LoginPage(),
          '/home': (context) => const MainScreen(),
        },
      ),
    );
  }
}
