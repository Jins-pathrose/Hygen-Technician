import 'package:equatable/equatable.dart';
import '../../data/models/notification_model.dart';

abstract class NotificationState extends Equatable {
  final int unreadCount;

  const NotificationState({this.unreadCount = 0});

  @override
  List<Object?> get props => [unreadCount];
}

class NotificationInitial extends NotificationState {
  const NotificationInitial({super.unreadCount = 0});
}

class NotificationLoading extends NotificationState {
  final bool unreadOnly;

  const NotificationLoading({
    super.unreadCount = 0,
    this.unreadOnly = false,
  });

  @override
  List<Object?> get props => [unreadCount, unreadOnly];
}

class NotificationLoaded extends NotificationState {
  final List<NotificationItem> notifications;
  final bool unreadOnly;
  final bool isRefreshing;
  final String? actionFeedback;

  const NotificationLoaded({
    required this.notifications,
    required super.unreadCount,
    this.unreadOnly = false,
    this.isRefreshing = false,
    this.actionFeedback,
  });

  NotificationLoaded copyWith({
    List<NotificationItem>? notifications,
    int? unreadCount,
    bool? unreadOnly,
    bool? isRefreshing,
    String? actionFeedback,
  }) {
    return NotificationLoaded(
      notifications: notifications ?? this.notifications,
      unreadCount: unreadCount ?? this.unreadCount,
      unreadOnly: unreadOnly ?? this.unreadOnly,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      actionFeedback: actionFeedback,
    );
  }

  @override
  List<Object?> get props => [
    notifications,
    unreadCount,
    unreadOnly,
    isRefreshing,
    actionFeedback,
  ];
}

class NotificationError extends NotificationState {
  final String message;

  const NotificationError({
    required this.message,
    super.unreadCount = 0,
  });

  @override
  List<Object?> get props => [message, unreadCount];
}
