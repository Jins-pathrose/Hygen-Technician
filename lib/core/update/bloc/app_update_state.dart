import 'package:equatable/equatable.dart';
import 'package:in_app_update/in_app_update.dart';
import '../app_update_policy.dart';

abstract class AppUpdateState extends Equatable {
  const AppUpdateState();

  @override
  List<Object?> get props => [];
}

/// Initial uninitialized state.
class AppUpdateInitial extends AppUpdateState {
  const AppUpdateInitial();
}

/// Currently querying Google Play Store for update availability.
class AppUpdateChecking extends AppUpdateState {
  final bool isManual;

  const AppUpdateChecking({this.isManual = false});

  @override
  List<Object?> get props => [isManual];
}

/// An update is available on Google Play.
class AppUpdateAvailable extends AppUpdateState {
  final AppUpdateInfo info;
  final AppUpdateType updateType;
  final int? currentVersionCode;
  final String? currentVersionName;
  final String? customMessage;

  const AppUpdateAvailable({
    required this.info,
    required this.updateType,
    this.currentVersionCode,
    this.currentVersionName,
    this.customMessage,
  });

  bool get isMandatory => updateType == AppUpdateType.immediate;
  bool get isFlexible => updateType == AppUpdateType.flexible;

  @override
  List<Object?> get props => [
        info,
        updateType,
        currentVersionCode,
        currentVersionName,
        customMessage,
      ];
}

/// A flexible background update is currently downloading.
class AppUpdateDownloading extends AppUpdateState {
  final AppUpdateInfo info;
  final InstallStatus installStatus;

  const AppUpdateDownloading({
    required this.info,
    required this.installStatus,
  });

  @override
  List<Object?> get props => [info, installStatus];
}

/// A flexible update has completed downloading and is ready to install.
class AppUpdateDownloaded extends AppUpdateState {
  final AppUpdateInfo info;

  const AppUpdateDownloaded({required this.info});

  @override
  List<Object?> get props => [info];
}

/// A mandatory (immediate) update is required, but the user either cancelled it
/// or it failed. The app remains in this state with a blocking UI until resolved.
class AppUpdateMandatoryBlocked extends AppUpdateState {
  final AppUpdateInfo? info;
  final String reason;
  final int? currentVersionCode;
  final int? availableVersionCode;
  final bool isRetrying;

  const AppUpdateMandatoryBlocked({
    this.info,
    required this.reason,
    this.currentVersionCode,
    this.availableVersionCode,
    this.isRetrying = false,
  });

  @override
  List<Object?> get props => [
        info,
        reason,
        currentVersionCode,
        availableVersionCode,
        isRetrying,
      ];
}

/// The installed version is the latest available or updates are not applicable.
class AppUpdateUpToDate extends AppUpdateState {
  final int? currentVersionCode;
  final bool isManual;

  const AppUpdateUpToDate({
    this.currentVersionCode,
    this.isManual = false,
  });

  @override
  List<Object?> get props => [currentVersionCode, isManual];
}

/// An error occurred during check or update execution.
class AppUpdateError extends AppUpdateState {
  final String message;
  final bool isManual;

  const AppUpdateError({
    required this.message,
    this.isManual = false,
  });

  @override
  List<Object?> get props => [message, isManual];
}

/// Optional update prompt was dismissed by the user for the current session.
class AppUpdateDismissed extends AppUpdateState {
  final AppUpdateInfo info;

  const AppUpdateDismissed({required this.info});

  @override
  List<Object?> get props => [info];
}
