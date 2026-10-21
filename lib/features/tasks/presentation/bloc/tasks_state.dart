import 'package:equatable/equatable.dart';

abstract class TasksState extends Equatable {
  const TasksState();

  @override
  List<Object?> get props => [];
}

class TasksInitial extends TasksState {
  const TasksInitial();
}

class TasksLoading extends TasksState {
  const TasksLoading();
}

class TasksLoaded extends TasksState {
  final List<dynamic> allTasks;
  final List<dynamic> filteredTasks;
  final String selectedFilter;
  final String searchQuery;
  final bool isRefreshing;

  const TasksLoaded({
    required this.allTasks,
    required this.filteredTasks,
    this.selectedFilter = 'All Tasks',
    this.searchQuery = '',
    this.isRefreshing = false,
  });

  TasksLoaded copyWith({
    List<dynamic>? allTasks,
    List<dynamic>? filteredTasks,
    String? selectedFilter,
    String? searchQuery,
    bool? isRefreshing,
  }) {
    return TasksLoaded(
      allTasks: allTasks ?? this.allTasks,
      filteredTasks: filteredTasks ?? this.filteredTasks,
      selectedFilter: selectedFilter ?? this.selectedFilter,
      searchQuery: searchQuery ?? this.searchQuery,
      isRefreshing: isRefreshing ?? this.isRefreshing,
    );
  }

  @override
  List<Object?> get props => [
        allTasks,
        filteredTasks,
        selectedFilter,
        searchQuery,
        isRefreshing,
      ];
}

class TasksError extends TasksState {
  final String message;

  const TasksError(this.message);

  @override
  List<Object?> get props => [message];
}
