import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../network/api_client.dart';
import '../network/token_manager.dart';
import '../../features/auth/data/repositories/auth_repository.dart';
import '../../features/leaderboard/data/repositories/leaderboard_repository.dart';
import '../../features/profile/data/repositories/profile_repository.dart';
import '../../features/tasks/data/repositories/task_repository.dart';
import '../../features/notifications/data/repositories/notification_repository.dart';
import '../services/notification_service.dart';
import '../update/app_update_service.dart';
import '../update/app_update_policy.dart';

late SharedPreferences prefs;
late TokenManager tokenManager;
late ApiClient apiClient;
late AuthRepository authRepository;
late ProfileRepository profileRepository;
late TaskRepository taskRepository;
late LeaderboardRepository leaderboardRepository;
late NotificationRepository notificationRepository;
late NotificationService notificationService;
late AppUpdateService appUpdateService;
late AppUpdatePolicy appUpdatePolicy;

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> initDependencies() async {
  prefs = await SharedPreferences.getInstance();
  tokenManager = TokenManager(prefs);
  
  apiClient = ApiClient(
    tokenManager: tokenManager,
    onLogout: () {
      // Use navigatorKey to navigate to Login
      navigatorKey.currentState?.pushNamedAndRemoveUntil('/login', (route) => false);
    },
  );

  authRepository = AuthRepository(
    apiClient: apiClient,
    tokenManager: tokenManager,
  );
  profileRepository = ProfileRepository(
    apiClient: apiClient,
    tokenManager: tokenManager,
  );
  taskRepository = TaskRepository(
    apiClient: apiClient,
  );
  leaderboardRepository = LeaderboardRepository(
    apiClient: apiClient,
  );
  notificationRepository = NotificationRepository(
    apiClient: apiClient,
    tokenManager: tokenManager,
  );
  notificationService = NotificationService.instance;
  appUpdatePolicy = const AppUpdatePolicy();
  appUpdateService = AppUpdateService(dio: apiClient.dio);
}
