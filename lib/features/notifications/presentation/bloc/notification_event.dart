import 'package:equatable/equatable.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

abstract class NotificationEvent extends Equatable {
  const NotificationEvent();

  @override
  List<Object?> get props => [];
}

class NotificationFetchRequested extends NotificationEvent {
  final bool unreadOnly;

  const NotificationFetchRequested({this.unreadOnly = false});

  @override
  List<Object?> get props => [unreadOnly];
}

class NotificationRefreshRequested extends NotificationEvent {
  const NotificationRefreshRequested();
}

class NotificationFilterChanged extends NotificationEvent {
  final bool unreadOnly;

  const NotificationFilterChanged(this.unreadOnly);

  @override
  List<Object?> get props => [unreadOnly];
}

class NotificationMarkAsReadRequested extends NotificationEvent {
  final int notificationId;

  const NotificationMarkAsReadRequested(this.notificationId);

  @override
  List<Object?> get props => [notificationId];
}

class NotificationMarkAllAsReadRequested extends NotificationEvent {
  const NotificationMarkAllAsReadRequested();
}

class NotificationUnreadCountFetchRequested extends NotificationEvent {
  const NotificationUnreadCountFetchRequested();
}

class NotificationReceivedInForeground extends NotificationEvent {
  final RemoteMessage message;

  const NotificationReceivedInForeground(this.message);

  @override
  List<Object?> get props => [message.messageId];
}
