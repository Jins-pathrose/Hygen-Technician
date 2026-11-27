import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/task_repository.dart';
import 'tasks_event.dart';
import 'tasks_state.dart';

class TasksBloc extends Bloc<TasksEvent, TasksState> {
  final TaskRepository taskRepository;

  TasksBloc({required this.taskRepository}) : super(const TasksInitial()) {
    on<TasksFetchRequested>(_onTasksFetchRequested);
    on<TasksRefreshRequested>(_onTasksRefreshRequested);
    on<TasksFilterChanged>(_onTasksFilterChanged);
    on<TasksSearchChanged>(_onTasksSearchChanged);
  }


  List<dynamic> _applyFilters({
    required List<dynamic> allTasks,
    required String filter,
    required String query,
  }) {
    var result = List<dynamic>.from(allTasks);

    if (filter == 'Pending') {
      result = result.where((t) {
        final status = (t['status'] ?? '').toString().toLowerCase();
        return status != 'completed' && status != 'cancelled';
      }).toList();
    } else if (filter == 'Completed') {
      result = result.where((t) {
        final status = (t['status'] ?? '').toString().toLowerCase();
        return status == 'completed';
      }).toList();
    }

    if (query.trim().isNotEmpty) {
      final q = query.trim().toLowerCase();
      result = result.where((t) {
        final contractCode = (t['contract_details']?['contract_code'] ??
                t['contract']?['contract_code'] ??
                t['task_id'] ??
                '')
            .toString()
            .toLowerCase();
        final customerName = (t['customer_details']?['customer_name'] ??
                t['customer']?['customer_name'] ??
                '')
            .toString()
            .toLowerCase();
        final productName = (t['product_details']?['product_name'] ??
                t['product']?['product_name'] ??
                '')
            .toString()
            .toLowerCase();
        final area = (t['site_details']?['area'] ??
                t['site_details']?['emirates_region'] ??
                '')
            .toString()
            .toLowerCase();

        return contractCode.contains(q) ||
            customerName.contains(q) ||
            productName.contains(q) ||
            area.contains(q);
      }).toList();
    }

    return result;
  }

  Future<void> _onTasksFetchRequested(
    TasksFetchRequested event,
    Emitter<TasksState> emit,
  ) async {
    final currentFilter = (state is TasksLoaded)
        ? (state as TasksLoaded).selectedFilter
        : 'All Tasks';
    final currentQuery = (state is TasksLoaded)
        ? (state as TasksLoaded).searchQuery
        : '';

    if (state is! TasksLoaded) {
      emit(const TasksLoading());
    }

    try {
      final tasks = await taskRepository.getTasks();
      final filtered = _applyFilters(
        allTasks: tasks,
        filter: currentFilter,
        query: currentQuery,
      );

      emit(TasksLoaded(
        allTasks: tasks,
        filteredTasks: filtered,
        selectedFilter: currentFilter,
        searchQuery: currentQuery,
        isRefreshing: false,
      ));
    } catch (e) {
      if (state is TasksLoaded) {
        // preserve
      } else {
        emit(const TasksError(
          'Failed to load tasks. Please check your connection and try again.',
        ));
      }
    }
  }

  Future<void> _onTasksRefreshRequested(
    TasksRefreshRequested event,
    Emitter<TasksState> emit,
  ) async {
    final currentFilter = (state is TasksLoaded)
        ? (state as TasksLoaded).selectedFilter
        : 'All Tasks';
    final currentQuery = (state is TasksLoaded)
        ? (state as TasksLoaded).searchQuery
        : '';

    if (state is TasksLoaded) {
      final current = state as TasksLoaded;
      emit(current.copyWith(isRefreshing: true));
    }

    try {
      final tasks = await taskRepository.getTasks();
      final filtered = _applyFilters(
        allTasks: tasks,
        filter: currentFilter,
        query: currentQuery,
      );

      emit(TasksLoaded(
        allTasks: tasks,
        filteredTasks: filtered,
        selectedFilter: currentFilter,
        searchQuery: currentQuery,
        isRefreshing: false,
      ));
    } catch (e) {
      if (state is TasksLoaded) {
        final current = state as TasksLoaded;
        emit(current.copyWith(isRefreshing: false));
      } else {
        emit(const TasksError('Failed to refresh tasks.'));
      }
    }
  }

  Future<void> _onTasksFilterChanged(
    TasksFilterChanged event,
    Emitter<TasksState> emit,
  ) async {
    if (state is TasksLoaded) {
      final current = state as TasksLoaded;
      final filtered = _applyFilters(
        allTasks: current.allTasks,
        filter: event.filter,
        query: current.searchQuery,
      );

      emit(current.copyWith(
        selectedFilter: event.filter,
        filteredTasks: filtered,
      ));
    } else {
      emit(const TasksLoading());
      try {
        final tasks = await taskRepository.getTasks();
        final filtered = _applyFilters(
          allTasks: tasks,
          filter: event.filter,
          query: '',
        );

        emit(TasksLoaded(
          allTasks: tasks,
          filteredTasks: filtered,
          selectedFilter: event.filter,
          searchQuery: '',
          isRefreshing: false,
        ));
      } catch (e) {
        emit(TasksError('Failed to filter tasks: $e'));
      }
    }
  }

  Future<void> _onTasksSearchChanged(
    TasksSearchChanged event,
    Emitter<TasksState> emit,
  ) async {
    if (state is TasksLoaded) {
      final current = state as TasksLoaded;
      final filtered = _applyFilters(
        allTasks: current.allTasks,
        filter: current.selectedFilter,
        query: event.query,
      );

      emit(current.copyWith(
        searchQuery: event.query,
        filteredTasks: filtered,
      ));
    }
  }
}
