import 'package:equatable/equatable.dart';

abstract class TasksEvent extends Equatable {
  const TasksEvent();

  @override
  List<Object?> get props => [];
}

class TasksFetchRequested extends TasksEvent {
  const TasksFetchRequested();
}

class TasksRefreshRequested extends TasksEvent {
  const TasksRefreshRequested();
}

class TasksFilterChanged extends TasksEvent {
  final String filter;

  const TasksFilterChanged(this.filter);

  @override
  List<Object?> get props => [filter];
}

class TasksSearchChanged extends TasksEvent {
  final String query;

  const TasksSearchChanged(this.query);

  @override
  List<Object?> get props => [query];
}
