import 'package:flutter/foundation.dart';
import 'package:hygen_technician/core/network/api_client.dart';
import 'package:hygen_technician/core/network/token_manager.dart';
import '../models/notification_model.dart';

class NotificationRepository {
  final ApiClient apiClient;
  final TokenManager tokenManager;

  NotificationRepository({required this.apiClient, required this.tokenManager});

  /// Registers the FCM device token with the backend.
  /// Skips duplicate registration if the same token is already marked as registered,
  /// unless [force] is true.
  Future<void> registerToken(String fcmToken, {bool force = false}) async {
    if (!tokenManager.isLoggedIn() || fcmToken.trim().isEmpty) {
      return;
    }

    final registeredToken = tokenManager.getRegisteredFcmToken();
    if (!force && registeredToken == fcmToken) {
      return;
    }

    try {
      final response = await apiClient.registerFcmToken(fcmToken);
      print("FCM TOKEN: ${response.data}");
      print("FCM TOKEN: ${response.statusCode}");
      print('data: ${response.data}');
      print('notificationnnnnnnnn');
      print(fcmToken);
      if (response.statusCode == 200 || response.statusCode == 201) {
        await tokenManager.saveRegisteredFcmToken(fcmToken);
        debugPrint(
          '[NotificationRepository] FCM token successfully registered with backend',
        );
      }
    } catch (e) {
      debugPrint(
        '[NotificationRepository] Error registering FCM token with backend: $e',
      );
    }
  }

  /// Unregisters the FCM device token from the backend before logout.
  Future<void> unregisterToken(String fcmToken) async {
    if (fcmToken.trim().isEmpty) return;
    try {
      await apiClient.unregisterFcmToken(fcmToken);
    } catch (_) {
      // Ignore unregistration errors so logout completes cleanly
    } finally {
      await tokenManager.clearRegisteredFcmToken();
    }
  }

  /// Fetches notifications from the backend.
  Future<NotificationListResponse> getNotifications({
    bool? unreadOnly,
    int? page,
  }) async {
    final response = await apiClient.getNotifications(
      unreadOnly: unreadOnly,
      page: page,
    );
    return NotificationListResponse.fromJson(response.data);
  }

  /// Fetches unread count from the backend.
  Future<int> getUnreadCount() async {
    try {
      final response = await apiClient.getNotifications(unreadOnly: true);
      final data = response.data;
      if (data is Map && data['unread_count'] != null) {
        return int.tryParse(data['unread_count'].toString()) ?? 0;
      }
      final parsed = NotificationListResponse.fromJson(data);
      return parsed.unreadCount;
    } catch (_) {
      return 0;
    }
  }

  /// Marks a single notification as read.
  Future<bool> markAsRead(int notificationId) async {
    try {
      final response = await apiClient.markNotificationAsRead(notificationId);
      return response.statusCode == 200 ||
          response.statusCode == 204 ||
          response.statusCode == 201;
    } catch (_) {
      return false;
    }
  }

  /// Marks all notifications as read.
  Future<bool> markAllAsRead() async {
    try {
      final response = await apiClient.markAllNotificationsAsRead();
      return response.statusCode == 200 ||
          response.statusCode == 204 ||
          response.statusCode == 201;
    } catch (_) {
      return false;
    }
  }
}
