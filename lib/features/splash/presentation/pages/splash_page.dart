import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hygen_technician/core/constants/assets.dart';
import 'package:hygen_technician/core/di/injection.dart';
import 'package:hygen_technician/core/update/app_update.dart';
import 'package:hygen_technician/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hygen_technician/features/auth/presentation/bloc/auth_state.dart';
import 'package:hygen_technician/features/auth/presentation/pages/login_page.dart';
import 'package:hygen_technician/features/home/presentation/pages/main_screen.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();

    // Check for updates automatically and ensure notification permissions after the initial screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AppUpdateBloc>().add(const AppUpdateCheckRequested());
        notificationService.requestPermissions();
      }
    });

    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      final authState = context.read<AuthBloc>().state;
      if (authState is AuthAuthenticated) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MainScreen()),
        ).then((_) {
          notificationService.handlePendingInitialNotification();
        });
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LoginPage()),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        // Handled after initial splash delay
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Image.asset(
            AppAssets.logo,
            width: 230,
            height: 56,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}
