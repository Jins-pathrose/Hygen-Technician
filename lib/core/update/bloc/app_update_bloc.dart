import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:in_app_update/in_app_update.dart';
import '../app_update_policy.dart';
import '../app_update_service.dart';
import 'app_update_event.dart';
import 'app_update_state.dart';

class AppUpdateBloc extends Bloc<AppUpdateEvent, AppUpdateState> {
  final AppUpdateService updateService;
  final AppUpdatePolicy policy;

  StreamSubscription<InstallStatus>? _installStatusSubscription;
  bool _hasCheckedInCurrentSession = false;
  AppUpdateInfo? _cachedUpdateInfo;
  int? _currentVersionCode;
  String? _currentVersionName;

  AppUpdateBloc({
    required this.updateService,
    this.policy = const AppUpdatePolicy(),
  }) : super(const AppUpdateInitial()) {
    on<AppUpdateCheckRequested>(_onCheckRequested);
    on<AppUpdateStartFlexibleRequested>(_onStartFlexibleRequested);
    on<AppUpdatePerformImmediateRequested>(_onPerformImmediateRequested);
    on<AppUpdateCompleteFlexibleRequested>(_onCompleteFlexibleRequested);
    on<AppUpdateInstallStatusChanged>(_onInstallStatusChanged);
    on<AppUpdateAppResumed>(_onAppResumed);
    on<AppUpdatePromptDismissed>(_onPromptDismissed);
    on<AppUpdateRetryImmediateRequested>(_onRetryImmediateRequested);
  }

  Future<void> _onCheckRequested(
    AppUpdateCheckRequested event,
    Emitter<AppUpdateState> emit,
  ) async {
    // Avoid repeatedly checking during the same session unless forced or manual
    if (!event.forceCheck && !event.isManual && _hasCheckedInCurrentSession) {
      if (state is AppUpdateDownloaded || state is AppUpdateMandatoryBlocked) {
        return;
      }
      return;
    }

    emit(AppUpdateChecking(isManual: event.isManual));

    try {
      // 1. Read installed package info
      final packageInfo = await updateService.getPackageInfo();
      _currentVersionName = packageInfo.version;
      _currentVersionCode = int.tryParse(packageInfo.buildNumber);

      // 2. Fetch optional remote configuration
      final remoteConfig = await updateService.fetchRemoteConfig();

      // 3. Query Google Play Store In-App Updates API
      final info = await updateService.checkForUpdate();

      if (info == null) {
        emit(AppUpdateUpToDate(
          currentVersionCode: _currentVersionCode,
          isManual: event.isManual,
        ));
        return;
      }

      _hasCheckedInCurrentSession = true;
      _cachedUpdateInfo = info;

      // Check if an update is already downloaded or in progress
      if (info.installStatus == InstallStatus.downloaded) {
        emit(AppUpdateDownloaded(info: info));
        return;
      }

      if (info.updateAvailability ==
          UpdateAvailability.developerTriggeredUpdateInProgress) {
        _listenToInstallStatus(info);
        emit(AppUpdateDownloading(
          info: info,
          installStatus: info.installStatus,
        ));
        return;
      }

      // Check if update is available
      if (info.updateAvailability == UpdateAvailability.updateAvailable) {
        final updateType = policy.resolveUpdateType(
          info: info,
          currentVersionCode: _currentVersionCode,
          remoteConfig: remoteConfig,
        );

        emit(AppUpdateAvailable(
          info: info,
          updateType: updateType,
          currentVersionCode: _currentVersionCode,
          currentVersionName: _currentVersionName,
          customMessage: remoteConfig?.message,
        ));

        // Automatically trigger the appropriate update flow
        if (updateType == AppUpdateType.immediate) {
          add(const AppUpdatePerformImmediateRequested());
        } else if (updateType == AppUpdateType.flexible) {
          add(const AppUpdateStartFlexibleRequested());
        }
      } else {
        emit(AppUpdateUpToDate(
          currentVersionCode: _currentVersionCode,
          isManual: event.isManual,
        ));
      }
    } catch (e) {
      debugPrint('[AppUpdateBloc] Check update error: $e');
      emit(AppUpdateError(
        message: 'Unable to check for updates: $e',
        isManual: event.isManual,
      ));
    }
  }

  Future<void> _onStartFlexibleRequested(
    AppUpdateStartFlexibleRequested event,
    Emitter<AppUpdateState> emit,
  ) async {
    final info = _cachedUpdateInfo;
    if (info == null) return;

    _listenToInstallStatus(info);
    emit(AppUpdateDownloading(
      info: info,
      installStatus: InstallStatus.downloading,
    ));

    final result = await updateService.startFlexibleUpdate();
    if (result == AppUpdateResult.userDeniedUpdate) {
      debugPrint('[AppUpdateBloc] Flexible update declined by user.');
      emit(AppUpdateDismissed(info: info));
    } else if (result == AppUpdateResult.inAppUpdateFailed) {
      debugPrint('[AppUpdateBloc] Flexible update failed.');
      emit(const AppUpdateError(
        message: 'Flexible update failed to initiate.',
        isManual: false,
      ));
    }
  }

  Future<void> _onPerformImmediateRequested(
    AppUpdatePerformImmediateRequested event,
    Emitter<AppUpdateState> emit,
  ) async {
    final info = _cachedUpdateInfo;
    final result = await updateService.performImmediateUpdate();

    if (result == AppUpdateResult.userDeniedUpdate) {
      emit(AppUpdateMandatoryBlocked(
        info: info,
        reason:
            'A mandatory update is required to continue using Hygen Technician. Please update to proceed.',
        currentVersionCode: _currentVersionCode,
        availableVersionCode: info?.availableVersionCode,
      ));
    } else if (result == AppUpdateResult.inAppUpdateFailed) {
      emit(AppUpdateMandatoryBlocked(
        info: info,
        reason:
            'The update process could not be completed. Please ensure you have an active internet connection and try again.',
        currentVersionCode: _currentVersionCode,
        availableVersionCode: info?.availableVersionCode,
      ));
    } else if (result == AppUpdateResult.success) {
      // Immediate update succeeded (Google Play will usually restart the app automatically)
      emit(AppUpdateUpToDate(
        currentVersionCode: info?.availableVersionCode ?? _currentVersionCode,
      ));
    }
  }

  Future<void> _onCompleteFlexibleRequested(
    AppUpdateCompleteFlexibleRequested event,
    Emitter<AppUpdateState> emit,
  ) async {
    try {
      await updateService.completeFlexibleUpdate();
    } catch (e) {
      emit(AppUpdateError(
        message: 'Failed to apply update: $e',
        isManual: true,
      ));
    }
  }

  void _onInstallStatusChanged(
    AppUpdateInstallStatusChanged event,
    Emitter<AppUpdateState> emit,
  ) {
    debugPrint('[AppUpdateBloc] Install status update: ${event.status}');
    final info = _cachedUpdateInfo;
    if (info == null) return;

    if (event.status == InstallStatus.downloaded) {
      emit(AppUpdateDownloaded(info: info));
    } else if (event.status == InstallStatus.downloading ||
        event.status == InstallStatus.pending) {
      emit(AppUpdateDownloading(
        info: info,
        installStatus: event.status,
      ));
    } else if (event.status == InstallStatus.failed) {
      emit(const AppUpdateError(
        message: 'Download failed. Will retry later.',
        isManual: false,
      ));
    } else if (event.status == InstallStatus.canceled) {
      emit(AppUpdateDismissed(info: info));
    }
  }

  Future<void> _onAppResumed(
    AppUpdateAppResumed event,
    Emitter<AppUpdateState> emit,
  ) async {
    debugPrint('[AppUpdateBloc] App resumed. Checking update install state...');

    // If currently blocked by mandatory update, re-check if update completed or re-prompt
    if (state is AppUpdateMandatoryBlocked) {
      final info = await updateService.checkForUpdate();
      if (info == null ||
          info.updateAvailability != UpdateAvailability.updateAvailable) {
        emit(AppUpdateUpToDate(currentVersionCode: _currentVersionCode));
      } else {
        // Still available/mandatory, re-invoke immediate flow
        add(const AppUpdatePerformImmediateRequested());
      }
      return;
    }

    // Check if background flexible download finished while app was minimized
    final info = await updateService.checkForUpdate();
    if (info != null) {
      _cachedUpdateInfo = info;
      if (info.installStatus == InstallStatus.downloaded) {
        emit(AppUpdateDownloaded(info: info));
      } else if (info.updateAvailability ==
          UpdateAvailability.developerTriggeredUpdateInProgress) {
        _listenToInstallStatus(info);
      }
    }
  }

  void _onPromptDismissed(
    AppUpdatePromptDismissed event,
    Emitter<AppUpdateState> emit,
  ) {
    if (_cachedUpdateInfo != null) {
      emit(AppUpdateDismissed(info: _cachedUpdateInfo!));
    }
  }

  void _onRetryImmediateRequested(
    AppUpdateRetryImmediateRequested event,
    Emitter<AppUpdateState> emit,
  ) {
    add(const AppUpdatePerformImmediateRequested());
  }

  void _listenToInstallStatus(AppUpdateInfo info) {
    _installStatusSubscription?.cancel();
    _installStatusSubscription =
        updateService.installUpdateListener.listen((status) {
      add(AppUpdateInstallStatusChanged(status));
    });
  }

  @override
  Future<void> close() {
    _installStatusSubscription?.cancel();
    return super.close();
  }
}
