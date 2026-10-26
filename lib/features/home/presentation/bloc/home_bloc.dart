import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hygen_technician/features/tasks/data/repositories/task_repository.dart';
import 'home_event.dart';
import 'home_state.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  final TaskRepository taskRepository;

  HomeBloc({required this.taskRepository}) : super(const HomeInitial()) {
    on<HomeFetchRequested>(_onHomeFetchRequested);
    on<HomeRefreshRequested>(_onHomeRefreshRequested);
    on<HomeDateSelected>(_onHomeDateSelected);
  }

  String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  Future<void> _onHomeFetchRequested(
    HomeFetchRequested event,
    Emitter<HomeState> emit,
  ) async {
    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);

    if (state is! HomeLoaded) {
      emit(const HomeLoading());
    }

    try {
      final todayDataFuture = taskRepository.getTodayTasks();
      final pointsSummaryFuture = taskRepository
          .getPointsSummary()
          .catchError((_) => <String, dynamic>{});

      final results = await Future.wait([
        todayDataFuture,
        pointsSummaryFuture,
      ]);

      final todayData = results[0];
      final pointsSummary = results[1];

      final summary = (todayData['summary'] is Map<String, dynamic>)
          ? todayData['summary'] as Map<String, dynamic>
          : <String, dynamic>{};

      final todayTasks = (todayData['tasks'] is List)
          ? todayData['tasks'] as List<dynamic>
          : (todayData['results'] is List ? todayData['results'] as List<dynamic> : []);

      List<dynamic> dateTasks = [];
      String? dateError;
      try {
        dateTasks = await taskRepository.getTasks(date: _formatDate(todayDate));
      } catch (e) {
        dateError = 'Could not load tasks for selected date';
      }

      emit(HomeLoaded(
        summary: summary,
        pointsSummary: pointsSummary,
        todayTasks: todayTasks,
        selectedDateTasks: dateTasks,
        selectedDate: todayDate,
        isRefreshing: false,
        isDateLoading: false,
        dateError: dateError,
      ));
    } catch (e) {
      if (state is HomeLoaded) {
        // preserve existing data
      } else {
        emit(const HomeError(
          'Failed to load dashboard data. Please check your connection and try again.',
        ));
      }
    }
  }

  Future<void> _onHomeRefreshRequested(
    HomeRefreshRequested event,
    Emitter<HomeState> emit,
  ) async {
    final currentDate = (state is HomeLoaded)
        ? (state as HomeLoaded).selectedDate
        : DateTime.now();

    if (state is HomeLoaded) {
      final current = state as HomeLoaded;
      emit(current.copyWith(isRefreshing: true));
    }

    try {
      final todayDataFuture = taskRepository.getTodayTasks();
      final pointsSummaryFuture = taskRepository
          .getPointsSummary()
          .catchError((_) => <String, dynamic>{});

      final results = await Future.wait([
        todayDataFuture,
        pointsSummaryFuture,
      ]);

      final todayData = results[0];
      final pointsSummary = results[1];

      final summary = (todayData['summary'] is Map<String, dynamic>)
          ? todayData['summary'] as Map<String, dynamic>
          : <String, dynamic>{};

      final todayTasks = (todayData['tasks'] is List)
          ? todayData['tasks'] as List<dynamic>
          : (todayData['results'] is List ? todayData['results'] as List<dynamic> : []);

      final dateTasks = await taskRepository.getTasks(date: _formatDate(currentDate));

      emit(HomeLoaded(
        summary: summary,
        pointsSummary: pointsSummary,
        todayTasks: todayTasks,
        selectedDateTasks: dateTasks,
        selectedDate: currentDate,
        isRefreshing: false,
        isDateLoading: false,
      ));
    } catch (e) {
      if (state is HomeLoaded) {
        final current = state as HomeLoaded;
        emit(current.copyWith(isRefreshing: false));
      } else {
        emit(const HomeError('Failed to refresh data.'));
      }
    }
  }

  Future<void> _onHomeDateSelected(
    HomeDateSelected event,
    Emitter<HomeState> emit,
  ) async {
    if (state is HomeLoaded) {
      final current = state as HomeLoaded;
      emit(current.copyWith(
        selectedDate: event.date,
        isDateLoading: true,
        dateError: null,
      ));

      try {
        final dateTasks = await taskRepository.getTasks(date: _formatDate(event.date));
        emit(current.copyWith(
          selectedDate: event.date,
          selectedDateTasks: dateTasks,
          isDateLoading: false,
          dateError: null,
        ));
      } catch (e) {
        emit(current.copyWith(
          selectedDate: event.date,
          isDateLoading: false,
          dateError: 'Could not load tasks for selected date',
        ));
      }
    }
  }
}
