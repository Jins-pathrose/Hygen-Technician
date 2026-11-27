import 'dart:convert';
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:hygen_technician/core/di/injection.dart';
import 'package:hygen_technician/features/notifications/data/repositories/notification_repository.dart';
import 'package:hygen_technician/features/notifications/presentation/bloc/notification_bloc.dart';
import 'package:hygen_technician/features/notifications/presentation/bloc/notification_event.dart';
import 'package:hygen_technician/features/notifications/presentation/pages/notifications_page.dart';
import 'package:hygen_technician/features/tasks/presentation/pages/task_detail_page.dart';
import 'package:hygen_technician/firebase_options.dart';

const String _kNotificationChannelId = 'hygen_technician_notifications';
const String _kNotificationChannelName = 'Hygen Technician Notifications';
const String _kNotificationChannelDescription =
    'Notifications for tasks and updates in Hygen Technician';
const String _kNotificationIcon = '@drawable/ic_notification';

/// Top-level background message handler for FCM
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (_) {
    // Firebase already initialized or platform specific
  }

  // If the push message has no notification payload (i.e. data-only push from backend),
  // Android OS will NOT show any system notification on its own.
  // We must show it explicitly using flutter_local_notifications.
  if (message.notification == null) {
    try {
      final localNotifications = FlutterLocalNotificationsPlugin();
      const androidSettings = AndroidInitializationSettings(_kNotificationIcon);
      const initSettings = InitializationSettings(android: androidSettings);
      await localNotifications.initialize(initSettings);

      const androidChannel = AndroidNotificationChannel(
        _kNotificationChannelId,
        _kNotificationChannelName,
        description: _kNotificationChannelDescription,
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      );

      await localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(androidChannel);

      final data = message.data;
      final title = data['title']?.toString() ?? 'Hygen Notification';
      final body = data['body']?.toString() ?? '';

      if (title.isNotEmpty || body.isNotEmpty) {
        final id = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        await localNotifications.show(
          id,
          title,
          body,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              _kNotificationChannelId,
              _kNotificationChannelName,
              channelDescription: _kNotificationChannelDescription,
              importance: Importance.max,
              priority: Priority.high,
              icon: _kNotificationIcon,
              playSound: true,
              enableVibration: true,
              visibility: NotificationVisibility.public,
              showWhen: true,
            ),
          ),
          payload: jsonEncode(data),
        );
      }
    } catch (e) {
      debugPrint('[firebaseMessagingBackgroundHandler] Error showing notification: $e');
    }
  }
}

class NotificationService {
  static final NotificationService instance = NotificationService._internal();

  NotificationService._internal();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  Map<String, dynamic>? _pendingInitialData;
  NotificationBloc? _notificationBloc;

  void attachNotificationBloc(NotificationBloc bloc) {
    _notificationBloc = bloc;
  }

  NotificationRepository get _repository => notificationRepository;

  /// Initializes local notifications, channels, permissions, and FCM listeners.
  Future<void> initialize() async {
    // 1. Setup local notifications first so plugin and channel are ready
    await _setupLocalNotifications();

    // 2. Request user permissions (safe on startup)
    await requestPermissions();

    // 3. Setup foreground notification options for iOS
    try {
      await _fcm.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
    } catch (_) {}

    // 4. Setup FCM listeners
    _setupMessageListeners();

    // 5. Check for terminated app notification launch
    await _checkInitialMessage();

    // 6. Listen for token refresh
    _fcm.onTokenRefresh.listen((newToken) {
      debugPrint('[NotificationService] FCM token refreshed: $newToken');
      registerDeviceToken(force: true);
    });
  }

  /// Explicitly requests system notification permissions from the OS.
  /// Can be called after UI is rendered to display the system dialog on Android 13+.
  Future<bool> requestPermissions() async {
    try {
      final fcmSettings = await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      bool androidGranted = true;
      if (Platform.isAndroid) {
        final granted = await _localNotifications
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission();
        androidGranted = granted ?? true;
      }

      final isAuthorized =
          (fcmSettings.authorizationStatus == AuthorizationStatus.authorized ||
              fcmSettings.authorizationStatus == AuthorizationStatus.provisional) &&
          androidGranted;

      debugPrint(
        '[NotificationService] Permission result: isAuthorized=$isAuthorized '
        '(FCM: ${fcmSettings.authorizationStatus}, Android: $androidGranted)',
      );

      return isAuthorized;
    } catch (e) {
      debugPrint('[NotificationService] Error requesting permissions: $e');
      return false;
    }
  }

  Future<void> _setupLocalNotifications() async {
    const androidSettings = AndroidInitializationSettings(_kNotificationIcon);
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null && payload.isNotEmpty) {
          try {
            final data = jsonDecode(payload);
            if (data is Map<String, dynamic>) {
              handleNotificationNavigation(data);
            }
          } catch (_) {
            handleNotificationNavigation(const {});
          }
        } else {
          handleNotificationNavigation(const {});
        }
      },
    );

    // Create high-importance Android Notification Channel
    const androidChannel = AndroidNotificationChannel(
      _kNotificationChannelId,
      _kNotificationChannelName,
      description: _kNotificationChannelDescription,
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
      showBadge: true,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(androidChannel);
  }

  void _setupMessageListeners() {
    // Foreground notifications: display local system notification & update bloc
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('[NotificationService] Received foreground FCM message: ${message.messageId}');
      _showLocalNotification(message);

      // Inform BLoC to update unread badge / refresh list
      if (_notificationBloc != null) {
        _notificationBloc!.add(NotificationReceivedInForeground(message));
      }
    });

    // Background notifications: user taps on OS notification tray
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('[NotificationService] User opened app from notification: ${message.messageId}');
      handleNotificationNavigation(message.data);
    });
  }

  Future<void> _checkInitialMessage() async {
    try {
      final initialMessage = await _fcm.getInitialMessage();
      if (initialMessage != null && initialMessage.data.isNotEmpty) {
        _pendingInitialData = initialMessage.data;
        debugPrint('[NotificationService] App launched from terminated state via notification: ${initialMessage.messageId}');
      }
    } catch (_) {}
  }

  /// Called after authentication state is restored and initial screen is loaded
  void handlePendingInitialNotification() {
    if (_pendingInitialData != null) {
      final data = Map<String, dynamic>.from(_pendingInitialData!);
      _pendingInitialData = null;
      Future.delayed(const Duration(milliseconds: 300), () {
        handleNotificationNavigation(data);
      });
    }
  }

  Future<void> _showLocalNotification(RemoteMessage message) async {
    final notification = message.notification;
    final data = message.data;

    final title =
        notification?.title ?? data['title']?.toString() ?? 'Hygen Notification';
    final body = notification?.body ?? data['body']?.toString() ?? '';

    // If both title and body are empty, do not show an empty banner
    if (title.isEmpty && body.isEmpty) return;

    final notificationId = DateTime.now().millisecondsSinceEpoch ~/ 1000;

    const androidDetails = AndroidNotificationDetails(
      _kNotificationChannelId,
      _kNotificationChannelName,
      channelDescription: _kNotificationChannelDescription,
      importance: Importance.max,
      priority: Priority.high,
      icon: _kNotificationIcon,
      playSound: true,
      enableVibration: true,
      visibility: NotificationVisibility.public,
      showWhen: true,
    );

    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );

    await _localNotifications.show(
      notificationId,
      title,
      body,
      details,
      payload: jsonEncode(data),
    );
  }

  /// Displays an immediate test system notification to verify channels and icons.
  Future<void> showTestNotification({
    String title = 'Hygen System Notification',
    String body = 'Push and system notifications are working properly!',
    Map<String, dynamic>? data,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      _kNotificationChannelId,
      _kNotificationChannelName,
      channelDescription: _kNotificationChannelDescription,
      importance: Importance.max,
      priority: Priority.high,
      icon: _kNotificationIcon,
      playSound: true,
      enableVibration: true,
      visibility: NotificationVisibility.public,
      showWhen: true,
    );

    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );

    final id = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    await _localNotifications.show(
      id,
      title,
      body,
      details,
      payload: jsonEncode(data ?? {'type': 'test'}),
    );
  }

  /// Registers the device's FCM token with the backend if user is authenticated.
  Future<void> registerDeviceToken({bool force = false}) async {
    if (!tokenManager.isLoggedIn()) {
      debugPrint('[NotificationService] Skipping token registration: user not logged in');
      return;
    }

    try {
      final token = await _fcm.getToken();
      if (token == null || token.trim().isEmpty) {
        debugPrint('[NotificationService] FCM token is null or empty');
        return;
      }

      await tokenManager.saveFcmToken(token);
      debugPrint('[NotificationService] FCM device token: $token');

      final registeredToken = tokenManager.getRegisteredFcmToken();
      if (!force && registeredToken == token) {
        debugPrint('[NotificationService] Token already registered with backend');
        return;
      }

      await _repository.registerToken(token, force: force);
    } catch (e) {
      debugPrint('[NotificationService] Error registering device token: $e');
    }
  }

  /// Unregisters the device's FCM token from the backend before completing logout.
  Future<void> unregisterDeviceToken() async {
    try {
      final token =
          tokenManager.getRegisteredFcmToken() ?? tokenManager.getFcmToken();
      if (token != null && token.isNotEmpty) {
        await _repository.unregisterToken(token);
        debugPrint('[NotificationService] FCM token unregistered from backend');
      }
    } catch (e) {
      debugPrint('[NotificationService] Error unregistering token: $e');
    } finally {
      await tokenManager.clearRegisteredFcmToken();
    }
  }

  /// Handles routing based on notification payload data.
  void handleNotificationNavigation(Map<String, dynamic> data) {
    final context = navigatorKey.currentContext;
    if (context == null) return;

    final notificationType = data['notification_type']?.toString();
    final dynamic rawTaskId = data['task_id'] ?? data['taskId'];

    if (notificationType == 'task_assigned' || rawTaskId != null) {
      final taskId = rawTaskId?.toString();
      final taskCode = data['task_code'] ??
          data['taskCode'] ??
          (taskId != null ? '#TS$taskId' : '#TS1025');
      final customerName = data['customer_name']?.toString() ?? 'Customer';
      final taskType = data['task_type']?.toString() ?? 'Installation';
      final date = data['scheduled_date']?.toString() ?? '';

      navigatorKey.currentState?.push(
        MaterialPageRoute(
          builder: (_) => TaskDetailPage(
            rawTaskId: taskId,
            taskId: taskCode,
            customerName: customerName,
            taskType: taskType,
            date: date,
          ),
        ),
      );
      return;
    }

    // Default fallback: Open in-app Notification Page
    navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => const NotificationsPage(),
      ),
    );
  }
}
