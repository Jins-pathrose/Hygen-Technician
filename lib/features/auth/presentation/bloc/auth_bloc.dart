import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hygen_technician/core/di/injection.dart';
import '../../data/repositories/auth_repository.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository authRepository;

  AuthBloc({required this.authRepository}) : super(const AuthInitial()) {
    on<AuthCheckRequested>(_onAuthCheckRequested);
    on<AuthLoginRequested>(_onAuthLoginRequested);
    on<AuthLogoutRequested>(_onAuthLogoutRequested);
  }

  Future<void> _onAuthCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (authRepository.isAuthenticated()) {
      final user = authRepository.getCachedUser() ?? {};
      emit(AuthAuthenticated(user: user));
      notificationService.registerDeviceToken();
    } else {
      emit(const AuthUnauthenticated());
    }
  }

  Future<void> _onAuthLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final data = await authRepository.login(
        emailOrPhone: event.emailOrPhone,
        password: event.password,
      );
      final user = (data['user'] is Map<String, dynamic>)
          ? data['user'] as Map<String, dynamic>
          : <String, dynamic>{};
      emit(AuthAuthenticated(user: user));
      notificationService.registerDeviceToken();
    } catch (e) {
      emit(const AuthFailure(
        errorMessage: 'Login failed. Please check your credentials and try again.',
      ));
    }
  }

  Future<void> _onAuthLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    await authRepository.logout();
    emit(const AuthUnauthenticated());
  }
}
