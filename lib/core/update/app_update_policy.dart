import 'package:in_app_update/in_app_update.dart';

/// The update presentation type to request from Google Play In-App Updates.
enum AppUpdateType {
  /// No update should be performed.
  none,

  /// Flexible update: downloads in the background while the user continues using the app.
  flexible,

  /// Immediate update: displays a full-screen blocking UI until updated.
  immediate,
}

/// Optional remote configuration model to control update policies dynamically
/// from a backend API or Firebase Remote Config without releasing a new app build.
class AppUpdateRemoteConfig {
  /// Minimum build/version code required to use the app.
  /// If the current installed version is less than this, immediate update is enforced.
  final int? minRequiredVersionCode;

  /// Global kill-switch or force update flag from remote config.
  final bool? forceUpdate;

  /// Preferred mode from remote configuration ('flexible' or 'immediate').
  final String? recommendedUpdateType;

  /// Optional message to display to the user explaining why update is required.
  final String? message;

  const AppUpdateRemoteConfig({
    this.minRequiredVersionCode,
    this.forceUpdate,
    this.recommendedUpdateType,
    this.message,
  });

  factory AppUpdateRemoteConfig.fromJson(Map<String, dynamic> json) {
    return AppUpdateRemoteConfig(
      minRequiredVersionCode: json['min_required_version_code'] as int? ??
          (json['min_version'] is int ? json['min_version'] as int : null),
      forceUpdate: json['force_update'] as bool? ??
          (json['is_mandatory'] as bool?) ??
          false,
      recommendedUpdateType: json['recommended_update_type'] as String? ??
          json['update_type'] as String?,
      message: json['message'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'min_required_version_code': minRequiredVersionCode,
        'force_update': forceUpdate,
        'recommended_update_type': recommendedUpdateType,
        'message': message,
      };
}

/// Strategy for resolving whether an available update should be flexible (optional)
/// or immediate (mandatory).
///
/// Priority of evaluation:
/// 1. Remote config / backend override (if configured).
/// 2. Google Play update priority (0 to 5, where >= threshold becomes immediate).
/// 3. Google Play staleness days (if update has been waiting for >= stalenessDaysThreshold).
/// 4. Default to flexible update, falling back to immediate only if flexible is unsupported.
class AppUpdatePolicy {
  /// Priority threshold on a 0-5 scale defined in Google Play Publishing API.
  /// Priority >= [priorityImmediateThreshold] triggers an immediate (mandatory) update.
  /// Google Play default is 0. Priority 4 or 5 is reserved for critical/breaking updates.
  final int priorityImmediateThreshold;

  /// If an update has been available on the device for this many days or longer,
  /// elevate it to an immediate update. Null disables staleness elevation.
  final int? stalenessDaysImmediateThreshold;

  /// Whether to fall back to flexible update if immediate update is requested
  /// but disallowed by the Google Play client.
  final bool allowFlexibleFallback;

  /// Whether to fall back to immediate update if flexible update is requested
  /// but disallowed by the Google Play client.
  final bool allowImmediateFallback;

  const AppUpdatePolicy({
    this.priorityImmediateThreshold = 4,
    this.stalenessDaysImmediateThreshold = 14,
    this.allowFlexibleFallback = true,
    this.allowImmediateFallback = true,
  });

  /// Evaluates the available [AppUpdateInfo] against the current app version and
  /// optional remote configuration to decide whether to launch an immediate or flexible update.
  AppUpdateType resolveUpdateType({
    required AppUpdateInfo info,
    int? currentVersionCode,
    AppUpdateRemoteConfig? remoteConfig,
  }) {
    // If no update is available according to Google Play Store, return none
    if (info.updateAvailability != UpdateAvailability.updateAvailable) {
      return AppUpdateType.none;
    }

    // 1. Remote configuration evaluation
    if (remoteConfig != null) {
      final bool isMandatedByRemote = (remoteConfig.forceUpdate == true) ||
          (remoteConfig.minRequiredVersionCode != null &&
              currentVersionCode != null &&
              currentVersionCode < remoteConfig.minRequiredVersionCode!);

      if (isMandatedByRemote) {
        if (info.immediateUpdateAllowed) {
          return AppUpdateType.immediate;
        } else if (allowFlexibleFallback && info.flexibleUpdateAllowed) {
          return AppUpdateType.flexible;
        }
      }

      if (remoteConfig.recommendedUpdateType?.toLowerCase() == 'immediate') {
        if (info.immediateUpdateAllowed) {
          return AppUpdateType.immediate;
        }
      } else if (remoteConfig.recommendedUpdateType?.toLowerCase() == 'flexible') {
        if (info.flexibleUpdateAllowed) {
          return AppUpdateType.flexible;
        }
      }
    }

    // 2. Google Play Developer API updatePriority evaluation (0 - 5)
    if (info.updatePriority >= priorityImmediateThreshold) {
      if (info.immediateUpdateAllowed) {
        return AppUpdateType.immediate;
      } else if (allowFlexibleFallback && info.flexibleUpdateAllowed) {
        return AppUpdateType.flexible;
      }
    }

    // 3. Client version staleness days evaluation
    final stalenessDays = info.clientVersionStalenessDays;
    final threshold = stalenessDaysImmediateThreshold;
    if (threshold != null && stalenessDays != null && stalenessDays >= threshold) {
      if (info.immediateUpdateAllowed) {
        return AppUpdateType.immediate;
      } else if (allowFlexibleFallback && info.flexibleUpdateAllowed) {
        return AppUpdateType.flexible;
      }
    }

    // 4. Default to flexible update for standard/optional releases
    if (info.flexibleUpdateAllowed) {
      return AppUpdateType.flexible;
    } else if (allowImmediateFallback && info.immediateUpdateAllowed) {
      return AppUpdateType.immediate;
    }

    return AppUpdateType.none;
  }
}
