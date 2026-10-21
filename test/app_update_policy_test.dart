import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:hygen_technician/core/update/app_update_policy.dart';

void main() {
  group('AppUpdatePolicy Tests', () {
    const policy = AppUpdatePolicy(
      priorityImmediateThreshold: 4,
      stalenessDaysImmediateThreshold: 14,
    );

    test('Returns none when no update is available', () {
      final info = AppUpdateInfo(
        updateAvailability: UpdateAvailability.updateNotAvailable,
        immediateUpdateAllowed: false,
        immediateAllowedPreconditions: [],
        flexibleUpdateAllowed: false,
        flexibleAllowedPreconditions: [],
        availableVersionCode: null,
        installStatus: InstallStatus.unknown,
        packageName: 'com.hygentechnician.hygen_technician',
        clientVersionStalenessDays: null,
        updatePriority: 0,
      );

      final type = policy.resolveUpdateType(info: info);
      expect(type, AppUpdateType.none);
    });

    test('Returns flexible for normal priority update (< 4)', () {
      final info = AppUpdateInfo(
        updateAvailability: UpdateAvailability.updateAvailable,
        immediateUpdateAllowed: true,
        immediateAllowedPreconditions: [],
        flexibleUpdateAllowed: true,
        flexibleAllowedPreconditions: [],
        availableVersionCode: 10,
        installStatus: InstallStatus.unknown,
        packageName: 'com.hygentechnician.hygen_technician',
        clientVersionStalenessDays: 3,
        updatePriority: 2,
      );

      final type = policy.resolveUpdateType(info: info);
      expect(type, AppUpdateType.flexible);
    });

    test('Returns immediate for high priority update (>= 4)', () {
      final info = AppUpdateInfo(
        updateAvailability: UpdateAvailability.updateAvailable,
        immediateUpdateAllowed: true,
        immediateAllowedPreconditions: [],
        flexibleUpdateAllowed: true,
        flexibleAllowedPreconditions: [],
        availableVersionCode: 12,
        installStatus: InstallStatus.unknown,
        packageName: 'com.hygentechnician.hygen_technician',
        clientVersionStalenessDays: 2,
        updatePriority: 5,
      );

      final type = policy.resolveUpdateType(info: info);
      expect(type, AppUpdateType.immediate);
    });

    test('Returns immediate when staleness exceeds threshold', () {
      final info = AppUpdateInfo(
        updateAvailability: UpdateAvailability.updateAvailable,
        immediateUpdateAllowed: true,
        immediateAllowedPreconditions: [],
        flexibleUpdateAllowed: true,
        flexibleAllowedPreconditions: [],
        availableVersionCode: 15,
        installStatus: InstallStatus.unknown,
        packageName: 'com.hygentechnician.hygen_technician',
        clientVersionStalenessDays: 20,
        updatePriority: 1,
      );

      final type = policy.resolveUpdateType(info: info);
      expect(type, AppUpdateType.immediate);
    });

    test('Remote config forces immediate update if forceUpdate is true', () {
      final info = AppUpdateInfo(
        updateAvailability: UpdateAvailability.updateAvailable,
        immediateUpdateAllowed: true,
        immediateAllowedPreconditions: [],
        flexibleUpdateAllowed: true,
        flexibleAllowedPreconditions: [],
        availableVersionCode: 20,
        installStatus: InstallStatus.unknown,
        packageName: 'com.hygentechnician.hygen_technician',
        clientVersionStalenessDays: 1,
        updatePriority: 0,
      );

      const remoteConfig = AppUpdateRemoteConfig(
        forceUpdate: true,
        message: 'Security update required',
      );

      final type = policy.resolveUpdateType(
        info: info,
        currentVersionCode: 5,
        remoteConfig: remoteConfig,
      );
      expect(type, AppUpdateType.immediate);
    });

    test('Remote config forces immediate update if version is below minimum', () {
      final info = AppUpdateInfo(
        updateAvailability: UpdateAvailability.updateAvailable,
        immediateUpdateAllowed: true,
        immediateAllowedPreconditions: [],
        flexibleUpdateAllowed: true,
        flexibleAllowedPreconditions: [],
        availableVersionCode: 20,
        installStatus: InstallStatus.unknown,
        packageName: 'com.hygentechnician.hygen_technician',
        clientVersionStalenessDays: 1,
        updatePriority: 0,
      );

      const remoteConfig = AppUpdateRemoteConfig(
        minRequiredVersionCode: 10,
      );

      final type = policy.resolveUpdateType(
        info: info,
        currentVersionCode: 5,
        remoteConfig: remoteConfig,
      );
      expect(type, AppUpdateType.immediate);
    });

    test('Falls back to flexible if immediate disallowed by Play Store', () {
      final info = AppUpdateInfo(
        updateAvailability: UpdateAvailability.updateAvailable,
        immediateUpdateAllowed: false, // Disallowed
        immediateAllowedPreconditions: [],
        flexibleUpdateAllowed: true,
        flexibleAllowedPreconditions: [],
        availableVersionCode: 25,
        installStatus: InstallStatus.unknown,
        packageName: 'com.hygentechnician.hygen_technician',
        clientVersionStalenessDays: 1,
        updatePriority: 5, // Demands immediate
      );

      final type = policy.resolveUpdateType(info: info);
      expect(type, AppUpdateType.flexible);
    });
  });
}
