import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hygen_technician/core/constants/colors.dart';
import 'package:hygen_technician/core/di/injection.dart';
import 'package:hygen_technician/core/widgets/shimmer_widgets.dart';
import 'package:hygen_technician/features/tasks/presentation/pages/task_detail_page.dart';
import '../../data/models/notification_model.dart';
import '../bloc/notification_bloc.dart';
import '../bloc/notification_event.dart';
import '../bloc/notification_state.dart';
import '../widgets/notification_item_card.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  @override
  void initState() {
    super.initState();
    context.read<NotificationBloc>().add(const NotificationFetchRequested());
  }

  void _onNotificationTapped(NotificationItem item) {
    if (!item.isRead) {
      context.read<NotificationBloc>().add(
            NotificationMarkAsReadRequested(item.id),
          );
    }

    final data = item.data;
    final dynamic rawTaskId = data['task_id'] ?? data['taskId'];
    final notificationType = item.notificationType;

    if (rawTaskId != null || notificationType == 'task_assigned') {
      final taskId = rawTaskId?.toString();
      final taskCode = data['task_code'] ?? data['taskCode'] ?? (taskId != null ? '#TS$taskId' : '#TS1025');
      final customerName = data['customer_name']?.toString() ?? 'Customer';
      final taskType = data['task_type']?.toString() ?? 'Installation';
      final date = data['scheduled_date']?.toString() ?? '';

      Navigator.of(context).push(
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
    }
  }

  void _markAllAsRead() {
    context.read<NotificationBloc>().add(const NotificationMarkAllAsReadRequested());
  }

  Future<void> _sendTestNotification() async {
    await notificationService.showTestNotification(
      title: 'Hygen System Notification',
      body: 'Push & system notifications are configured and working properly!',
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Test notification sent! Check your notification tray.'),
          backgroundColor: Color(0xFF16A34A),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFD),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Notifications',
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF0F172A),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.notifications_active_outlined,
              size: 22,
              color: Color(0xFF475569),
            ),
            tooltip: 'Send Test Notification',
            onPressed: _sendTestNotification,
          ),
          BlocBuilder<NotificationBloc, NotificationState>(
            builder: (context, state) {
              final unreadCount = state.unreadCount;
              if (unreadCount == 0) return const SizedBox.shrink();

              return TextButton(
                onPressed: _markAllAsRead,
                child: Text(
                  'Mark all read',
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: _buildFilterTabs(),
        ),
      ),
      body: BlocConsumer<NotificationBloc, NotificationState>(
        listener: (context, state) {
          if (state is NotificationLoaded && state.actionFeedback != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.actionFeedback!),
                duration: const Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is NotificationLoading) {
            return _buildShimmerList();
          }

          if (state is NotificationError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: const BoxDecoration(
                        color: Color(0xFFFEE2E2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.error_outline_rounded,
                        color: Color(0xFFDC2626),
                        size: 36,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      state.message,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () {
                        context.read<NotificationBloc>().add(
                              const NotificationRefreshRequested(),
                            );
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          final notifications =
              state is NotificationLoaded ? state.notifications : <NotificationItem>[];

          if (notifications.isEmpty) {
            final unreadOnly = state is NotificationLoaded && state.unreadOnly;
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: const BoxDecoration(
                        color: Color(0xFFEEF2F6),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.notifications_none_rounded,
                        size: 40,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      unreadOnly
                          ? 'No unread notifications'
                          : 'No notifications yet',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      unreadOnly
                          ? 'You are all caught up on your tasks and alerts.'
                          : 'Notifications about assigned tasks and updates will appear here.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              context.read<NotificationBloc>().add(
                    const NotificationRefreshRequested(),
                  );
            },
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              itemCount: notifications.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = notifications[index];
                return NotificationItemCard(
                  item: item,
                  onTap: () => _onNotificationTapped(item),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildFilterTabs() {
    return BlocBuilder<NotificationBloc, NotificationState>(
      builder: (context, state) {
        final unreadOnly = state is NotificationLoaded
            ? state.unreadOnly
            : (state is NotificationLoading ? state.unreadOnly : false);
        final unreadCount = state.unreadCount;

        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(
              bottom: BorderSide(color: Color(0xFFE2E8F0), width: 1),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              _buildFilterChip(
                label: 'All',
                isSelected: !unreadOnly,
                onTap: () {
                  if (unreadOnly) {
                    context.read<NotificationBloc>().add(
                          const NotificationFilterChanged(false),
                        );
                  }
                },
              ),
              const SizedBox(width: 8),
              _buildFilterChip(
                label: unreadCount > 0 ? 'Unread ($unreadCount)' : 'Unread',
                isSelected: unreadOnly,
                onTap: () {
                  if (!unreadOnly) {
                    context.read<NotificationBloc>().add(
                          const NotificationFilterChanged(true),
                        );
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              color: isSelected ? Colors.white : const Color(0xFF64748B),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShimmerList() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 6,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, __) => AppShimmer(
        child: Container(
          height: 96,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}
