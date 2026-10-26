import 'package:equatable/equatable.dart';

abstract class HomeState extends Equatable {
  const HomeState();

  @override
  List<Object?> get props => [];
}

class HomeInitial extends HomeState {
  const HomeInitial();
}

class HomeLoading extends HomeState {
  const HomeLoading();
}

class HomeLoaded extends HomeState {
  final Map<String, dynamic> summary;
  final Map<String, dynamic> pointsSummary;
  final List<dynamic> todayTasks;
  final List<dynamic> selectedDateTasks;
  final DateTime selectedDate;
  final bool isRefreshing;
  final bool isDateLoading;
  final String? todayError;
  final String? dateError;

  const HomeLoaded({
    this.summary = const {},
    this.pointsSummary = const {},
    this.todayTasks = const [],
    this.selectedDateTasks = const [],
    required this.selectedDate,
    this.isRefreshing = false,
    this.isDateLoading = false,
    this.todayError,
    this.dateError,
  });

  HomeLoaded copyWith({
    Map<String, dynamic>? summary,
    Map<String, dynamic>? pointsSummary,
    List<dynamic>? todayTasks,
    List<dynamic>? selectedDateTasks,
    DateTime? selectedDate,
    bool? isRefreshing,
    bool? isDateLoading,
    String? todayError,
    String? dateError,
  }) {
    return HomeLoaded(
      summary: summary ?? this.summary,
      pointsSummary: pointsSummary ?? this.pointsSummary,
      todayTasks: todayTasks ?? this.todayTasks,
      selectedDateTasks: selectedDateTasks ?? this.selectedDateTasks,
      selectedDate: selectedDate ?? this.selectedDate,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isDateLoading: isDateLoading ?? this.isDateLoading,
      todayError: todayError,
      dateError: dateError,
    );
  }

  @override
  List<Object?> get props => [
        summary,
        pointsSummary,
        todayTasks,
        selectedDateTasks,
        selectedDate,
        isRefreshing,
        isDateLoading,
        todayError,
        dateError,
      ];
}

class HomeError extends HomeState {
  final String message;

  const HomeError(this.message);

  @override
  List<Object?> get props => [message];
}
