import 'package:equatable/equatable.dart';
import 'package:in_app_update/in_app_update.dart';

abstract class AppUpdateEvent extends Equatable {
  const AppUpdateEvent();

  @override
  List<Object?> get props => [];
}

/// Dispatched to check if an update is available on Google Play.
class AppUpdateCheckRequested extends AppUpdateEvent {
  /// Whether to bypass session-level throttling and force an update check.
  final bool forceCheck;

  /// Whether this check was manually triggered by the user (e.g. from Profile/Settings).
  final bool isManual;

  const AppUpdateCheckRequested({
    this.forceCheck = false,
    this.isManual = false,
  });

  @override
  List<Object?> get props => [forceCheck, isManual];
}

/// Dispatched to start downloading a flexible update in the background.
class AppUpdateStartFlexibleRequested extends AppUpdateEvent {
  const AppUpdateStartFlexibleRequested();
}

/// Dispatched to trigger Google Play's official full-screen immediate update flow.
class AppUpdatePerformImmediateRequested extends AppUpdateEvent {
  const AppUpdatePerformImmediateRequested();
}

/// Dispatched when the user clicks 'Restart' to apply a downloaded flexible update.
class AppUpdateCompleteFlexibleRequested extends AppUpdateEvent {
  const AppUpdateCompleteFlexibleRequested();
}

/// Dispatched when [InAppUpdate.installUpdateListener] emits a new [InstallStatus].
class AppUpdateInstallStatusChanged extends AppUpdateEvent {
  final InstallStatus status;

  const AppUpdateInstallStatusChanged(this.status);

  @override
  List<Object?> get props => [status];
}

/// Dispatched when the host app resumes from background (AppLifecycleState.resumed).
class AppUpdateAppResumed extends AppUpdateEvent {
  const AppUpdateAppResumed();
}

/// Dispatched when an optional update prompt is dismissed for the current session.
class AppUpdatePromptDismissed extends AppUpdateEvent {
  const AppUpdatePromptDismissed();
}

/// Dispatched when user clicks 'Retry' on the mandatory update blocked screen.
class AppUpdateRetryImmediateRequested extends AppUpdateEvent {
  const AppUpdateRetryImmediateRequested();
}
