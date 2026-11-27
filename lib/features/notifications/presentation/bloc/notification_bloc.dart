import 'dart:math' as math;
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/notification_repository.dart';
import 'notification_event.dart';
import 'notification_state.dart';

class NotificationBloc extends Bloc<NotificationEvent, NotificationState> {
  final NotificationRepository notificationRepository;

  NotificationBloc({required this.notificationRepository})
      : super(const NotificationInitial()) {
    on<NotificationFetchRequested>(_onFetchRequested);
    on<NotificationRefreshRequested>(_onRefreshRequested);
    on<NotificationFilterChanged>(_onFilterChanged);
    on<NotificationMarkAsReadRequested>(_onMarkAsReadRequested);
    on<NotificationMarkAllAsReadRequested>(_onMarkAllAsReadRequested);
    on<NotificationUnreadCountFetchRequested>(_onUnreadCountFetchRequested);
    on<NotificationReceivedInForeground>(_onReceivedInForeground);
  }

  Future<void> _onFetchRequested(
    NotificationFetchRequested event,
    Emitter<NotificationState> emit,
  ) async {
    final currentUnread = state.unreadCount;
    emit(NotificationLoading(
      unreadCount: currentUnread,
      unreadOnly: event.unreadOnly,
    ));

    try {
      final response = await notificationRepository.getNotifications(
        unreadOnly: event.unreadOnly,
      );
      emit(NotificationLoaded(
        notifications: response.results,
        unreadCount: response.unreadCount,
        unreadOnly: event.unreadOnly,
      ));
    } catch (e) {
      emit(NotificationError(
        message: 'Failed to load notifications. Please check your connection.',
        unreadCount: currentUnread,
      ));
    }
  }

  Future<void> _onRefreshRequested(
    NotificationRefreshRequested event,
    Emitter<NotificationState> emit,
  ) async {
    final currentState = state;
    final unreadOnly = currentState is NotificationLoaded ? currentState.unreadOnly : false;

    if (currentState is NotificationLoaded) {
      emit(currentState.copyWith(isRefreshing: true));
    }

    try {
      final response = await notificationRepository.getNotifications(
        unreadOnly: unreadOnly,
      );
      emit(NotificationLoaded(
        notifications: response.results,
        unreadCount: response.unreadCount,
        unreadOnly: unreadOnly,
        isRefreshing: false,
      ));
    } catch (_) {
      if (currentState is NotificationLoaded) {
        emit(currentState.copyWith(isRefreshing: false));
      } else {
        emit(NotificationError(
          message: 'Failed to refresh notifications.',
          unreadCount: currentState.unreadCount,
        ));
      }
    }
  }

  Future<void> _onFilterChanged(
    NotificationFilterChanged event,
    Emitter<NotificationState> emit,
  ) async {
    add(NotificationFetchRequested(unreadOnly: event.unreadOnly));
  }

  Future<void> _onMarkAsReadRequested(
    NotificationMarkAsReadRequested event,
    Emitter<NotificationState> emit,
  ) async {
    final currentState = state;
    if (currentState is! NotificationLoaded) return;

    final targetIndex = currentState.notifications.indexWhere(
      (n) => n.id == event.notificationId,
    );
    if (targetIndex == -1) return;

    final item = currentState.notifications[targetIndex];
    if (item.isRead) return; // Already read

    // Optimistically update item
    final updatedList = List.of(currentState.notifications);
    final updatedItem = item.copyWith(isRead: true, readAt: DateTime.now());

    if (currentState.unreadOnly) {
      updatedList.removeAt(targetIndex);
    } else {
      updatedList[targetIndex] = updatedItem;
    }

    final newUnreadCount = math.max(0, currentState.unreadCount - 1);
    emit(currentState.copyWith(
      notifications: updatedList,
      unreadCount: newUnreadCount,
    ));

    // Send API call in background
    await notificationRepository.markAsRead(event.notificationId);
  }

  Future<void> _onMarkAllAsReadRequested(
    NotificationMarkAllAsReadRequested event,
    Emitter<NotificationState> emit,
  ) async {
    final currentState = state;
    if (currentState is! NotificationLoaded) return;

    final updatedList = currentState.unreadOnly
        ? <dynamic>[]
        : currentState.notifications
            .map((n) => n.copyWith(isRead: true, readAt: DateTime.now()))
            .toList();

    emit(currentState.copyWith(
      notifications: List.from(updatedList),
      unreadCount: 0,
      actionFeedback: 'All notifications marked as read',
    ));

    await notificationRepository.markAllAsRead();
  }

  Future<void> _onUnreadCountFetchRequested(
    NotificationUnreadCountFetchRequested event,
    Emitter<NotificationState> emit,
  ) async {
    try {
      final unreadCount = await notificationRepository.getUnreadCount();
      if (state is NotificationLoaded) {
        emit((state as NotificationLoaded).copyWith(unreadCount: unreadCount));
      } else if (state is NotificationInitial) {
        emit(NotificationLoaded(
          notifications: const [],
          unreadCount: unreadCount,
          unreadOnly: false,
        ));
      }
    } catch (_) {}
  }

  Future<void> _onReceivedInForeground(
    NotificationReceivedInForeground event,
    Emitter<NotificationState> emit,
  ) async {
    final newCount = state.unreadCount + 1;
    if (state is NotificationLoaded) {
      emit((state as NotificationLoaded).copyWith(unreadCount: newCount));
      // Refresh list to display the new notification
      add(const NotificationRefreshRequested());
    } else {
      add(const NotificationUnreadCountFetchRequested());
    }
  }
}
