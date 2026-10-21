import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'app_update_policy.dart';

/// Service responsible for communicating with Google Play In-App Updates API,
/// reading installed app package info, and optionally fetching remote update policies.
class AppUpdateService {
  final Dio? _dio;
  PackageInfo? _cachedPackageInfo;

  AppUpdateService({Dio? dio}) : _dio = dio;

  /// Returns whether In-App Updates are supported on this operating system.
  /// Google Play In-App Updates is only available on Android.
  bool get isPlatformSupported => !kIsWeb && Platform.isAndroid;

  /// Retrieves current package information (versionName, buildNumber/versionCode, packageName).
  Future<PackageInfo> getPackageInfo() async {
    if (_cachedPackageInfo != null) {
      return _cachedPackageInfo!;
    }
    _cachedPackageInfo = await PackageInfo.fromPlatform();
    return _cachedPackageInfo!;
  }

  /// Parses the current Android versionCode from package build number.
  Future<int?> getCurrentVersionCode() async {
    try {
      final info = await getPackageInfo();
      return int.tryParse(info.buildNumber);
    } catch (e) {
      debugPrint('[AppUpdateService] Failed to read versionCode: $e');
      return null;
    }
  }

  /// Checks Google Play Store for an available update.
  ///
  /// Returns null if the platform is unsupported, Google Play Store is not found,
  /// the app is not signed/distributed via Google Play (e.g., debug APK / sideloaded),
  /// or if there is no network connection.
  Future<AppUpdateInfo?> checkForUpdate() async {
    if (!isPlatformSupported) {
      debugPrint('[AppUpdateService] In-App Updates skipped: Not running on Android.');
      return null;
    }

    try {
      final AppUpdateInfo info = await InAppUpdate.checkForUpdate();
      debugPrint('[AppUpdateService] Check succeeded: '
          'availability=${info.updateAvailability}, '
          'availableVersionCode=${info.availableVersionCode}, '
          'immediateAllowed=${info.immediateUpdateAllowed}, '
          'flexibleAllowed=${info.flexibleUpdateAllowed}, '
          'priority=${info.updatePriority}, '
          'installStatus=${info.installStatus}');
      return info;
    } catch (e, stack) {
      _handleUpdateException('checkForUpdate', e, stack);
      return null;
    }
  }

  /// Starts the flexible update download in the background.
  /// The user can continue using the application while the update is downloading.
  Future<AppUpdateResult> startFlexibleUpdate() async {
    if (!isPlatformSupported) {
      return AppUpdateResult.inAppUpdateFailed;
    }

    try {
      debugPrint('[AppUpdateService] Starting flexible update...');
      final result = await InAppUpdate.startFlexibleUpdate();
      debugPrint('[AppUpdateService] Flexible update start result: $result');
      return result;
    } catch (e, stack) {
      _handleUpdateException('startFlexibleUpdate', e, stack);
      return AppUpdateResult.inAppUpdateFailed;
    }
  }

  /// Performs an immediate, blocking update handled by Google Play's full-screen UI.
  /// The user must finish or cancel the update before continuing.
  Future<AppUpdateResult> performImmediateUpdate() async {
    if (!isPlatformSupported) {
      return AppUpdateResult.inAppUpdateFailed;
    }

    try {
      debugPrint('[AppUpdateService] Performing immediate update...');
      final result = await InAppUpdate.performImmediateUpdate();
      debugPrint('[AppUpdateService] Immediate update result: $result');
      return result;
    } catch (e, stack) {
      _handleUpdateException('performImmediateUpdate', e, stack);
      return AppUpdateResult.inAppUpdateFailed;
    }
  }

  /// Completes a flexible update by requesting Google Play to install the downloaded update
  /// and restart the application.
  Future<void> completeFlexibleUpdate() async {
    if (!isPlatformSupported) return;

    try {
      debugPrint('[AppUpdateService] Completing flexible update (restart)...');
      await InAppUpdate.completeFlexibleUpdate();
    } catch (e, stack) {
      _handleUpdateException('completeFlexibleUpdate', e, stack);
      rethrow;
    }
  }

  /// Stream of installation events emitted during a flexible update download.
  /// Emits values such as [InstallStatus.downloading], [InstallStatus.downloaded], [InstallStatus.failed].
  Stream<InstallStatus> get installUpdateListener {
    if (!isPlatformSupported) {
      return const Stream.empty();
    }
    return InAppUpdate.installUpdateListener;
  }

  /// Fetches optional remote update configuration if an endpoint is provided
  /// via the `APP_UPDATE_CONFIG_URL` environment variable.
  /// Returns null if not configured or if the request fails.
  Future<AppUpdateRemoteConfig?> fetchRemoteConfig() async {
    final configUrl = dotenv.env['APP_UPDATE_CONFIG_URL'];
    if (configUrl == null || configUrl.trim().isEmpty) {
      return null;
    }

    try {
      final client = _dio ?? Dio();
      final response = await client.get<Map<String, dynamic>>(
        configUrl.trim(),
        options: Options(
          sendTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 5),
        ),
      );

      if (response.data != null) {
        return AppUpdateRemoteConfig.fromJson(response.data!);
      }
    } catch (e) {
      debugPrint('[AppUpdateService] Remote config check skipped/failed: $e');
    }
    return null;
  }

  /// Handles and logs update exceptions cleanly without crashing the host app.
  void _handleUpdateException(String operation, Object error, StackTrace stack) {
    final errorString = error.toString().toLowerCase();

    if (errorString.contains('not_owned') ||
        errorString.contains('app_not_owned') ||
        errorString.contains('install_source') ||
        errorString.contains('error_app_not_owned')) {
      debugPrint('[AppUpdateService] $operation: App is sideloaded or not installed '
          'via Google Play Store. In-App Updates requires Google Play distribution.');
    } else if (errorString.contains('play_store_not_found') ||
        errorString.contains('gms') ||
        errorString.contains('package_not_found')) {
      debugPrint('[AppUpdateService] $operation: Google Play Store app not available on this device.');
    } else if (errorString.contains('network') ||
        errorString.contains('socket') ||
        errorString.contains('connection')) {
      debugPrint('[AppUpdateService] $operation: Network unavailable. Update check skipped.');
    } else {
      debugPrint('[AppUpdateService] $operation encountered error: $error');
    }
  }
}
