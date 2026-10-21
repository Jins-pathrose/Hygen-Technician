import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../constants/colors.dart';
import '../bloc/app_update_bloc.dart';
import '../bloc/app_update_event.dart';
import '../bloc/app_update_state.dart';
import 'mandatory_update_view.dart';

/// Global listener widget that integrates with [AppUpdateBloc] and application lifecycle.
///
/// Features:
/// - Detects when app resumes from background to check for completed updates.
/// - Shows a styled SnackBar when a flexible update has downloaded in the background.
/// - Renders a blocking [MandatoryUpdateView] when an immediate update is required.
class AppUpdateListener extends StatefulWidget {
  final Widget child;

  const AppUpdateListener({
    super.key,
    required this.child,
  });

  @override
  State<AppUpdateListener> createState() => _AppUpdateListenerState();
}

class _AppUpdateListenerState extends State<AppUpdateListener>
    with WidgetsBindingObserver {
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>?
      _activeSnackBarController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _activeSnackBarController?.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<AppUpdateBloc>().add(const AppUpdateAppResumed());
    }
  }

  void _showDownloadedSnackBar(BuildContext context) {
    _activeSnackBarController?.close();

    final scaffoldMessenger = ScaffoldMessenger.maybeOf(context);
    if (scaffoldMessenger == null) return;

    _activeSnackBarController = scaffoldMessenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: AppColors.success,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Update Ready to Install',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'Restart the app to complete the update.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.textPrimary,
        duration: const Duration(days: 1), // Persist until user acts
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        action: SnackBarAction(
          label: 'RESTART',
          textColor: AppColors.primary,
          onPressed: () {
            context
                .read<AppUpdateBloc>()
                .add(const AppUpdateCompleteFlexibleRequested());
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AppUpdateBloc, AppUpdateState>(
      listener: (context, state) {
        if (state is AppUpdateDownloaded) {
          _showDownloadedSnackBar(context);
        } else if (state is AppUpdateUpToDate && state.isManual) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            const SnackBar(
              content: Text('Hygen Technician is up to date!'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else if (state is AppUpdateError && state.isManual) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: Colors.red.shade700,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      builder: (context, state) {
        // If a mandatory update is active and blocked, display fullscreen blocker
        if (state is AppUpdateMandatoryBlocked) {
          return Stack(
            children: [
              widget.child,
              MandatoryUpdateView(state: state),
            ],
          );
        }

        return widget.child;
      },
    );
  }
}
