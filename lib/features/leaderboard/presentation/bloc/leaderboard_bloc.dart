import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/leaderboard_repository.dart';
import 'leaderboard_event.dart';
import 'leaderboard_state.dart';

class LeaderboardBloc extends Bloc<LeaderboardEvent, LeaderboardState> {
  final LeaderboardRepository leaderboardRepository;

  LeaderboardBloc({required this.leaderboardRepository})
      : super(const LeaderboardInitial()) {
    on<LeaderboardFetchRequested>(_onLeaderboardFetchRequested);
    on<LeaderboardRefreshRequested>(_onLeaderboardRefreshRequested);
    on<LeaderboardPeriodChanged>(_onLeaderboardPeriodChanged);
  }

  Future<void> _onLeaderboardFetchRequested(
    LeaderboardFetchRequested event,
    Emitter<LeaderboardState> emit,
  ) async {
    emit(const LeaderboardLoading());

    final now = DateTime.now();
    final month = event.month ?? now.month;
    final year = event.year ?? now.year;

    Map<String, dynamic>? leaderboardData;
    Map<String, dynamic>? pointsData;
    String? errorMsg;

    try {
      leaderboardData = await leaderboardRepository.getLeaderboard(
        month: month,
        year: year,
      );
    } catch (e) {
      errorMsg = e.toString().replaceFirst('Exception: ', '');
    }

    try {
      pointsData = await leaderboardRepository.getPoints();
    } catch (_) {
      // Non-fatal if points history endpoint fails
    }

    if (leaderboardData != null) {
      final period = leaderboardData['period']?.toString() ??
          pointsData?['period']?.toString() ??
          'This Month';
      final rawLeaderboard = leaderboardData['leaderboard'];
      final leaderboardList =
          (rawLeaderboard is List) ? rawLeaderboard : <dynamic>[];
      final mySummary =
          (leaderboardData['my_summary'] is Map<String, dynamic>)
              ? leaderboardData['my_summary'] as Map<String, dynamic>
              : (pointsData?['my_summary'] is Map<String, dynamic>)
                  ? pointsData!['my_summary'] as Map<String, dynamic>
                  : <String, dynamic>{};

      emit(LeaderboardLoaded(
        period: period,
        selectedMonth: month,
        selectedYear: year,
        leaderboard: leaderboardList,
        mySummary: mySummary,
        pointsData: pointsData,
        isRefreshing: false,
      ));
    } else {
      emit(LeaderboardError(
        errorMsg ?? 'Failed to load leaderboard. Please try again.',
      ));
    }
  }

  Future<void> _onLeaderboardRefreshRequested(
    LeaderboardRefreshRequested event,
    Emitter<LeaderboardState> emit,
  ) async {
    int? month;
    int? year;
    LeaderboardLoaded? currentLoaded;

    if (state is LeaderboardLoaded) {
      currentLoaded = state as LeaderboardLoaded;
      month = currentLoaded.selectedMonth;
      year = currentLoaded.selectedYear;
      emit(currentLoaded.copyWith(isRefreshing: true));
    } else {
      final now = DateTime.now();
      month = now.month;
      year = now.year;
      emit(const LeaderboardLoading());
    }

    try {
      final results = await Future.wait([
        leaderboardRepository.getLeaderboard(month: month, year: year),
        leaderboardRepository.getPoints(),
      ]);

      final leaderboardData = results[0];
      final pointsData = results[1];

      final period = leaderboardData['period']?.toString() ??
          currentLoaded?.period ??
          'This Month';
      final rawLeaderboard = leaderboardData['leaderboard'];
      final leaderboardList =
          (rawLeaderboard is List) ? rawLeaderboard : <dynamic>[];
      final mySummary =
          (leaderboardData['my_summary'] is Map<String, dynamic>)
              ? leaderboardData['my_summary'] as Map<String, dynamic>
              : (pointsData['my_summary'] is Map<String, dynamic>)
                  ? pointsData['my_summary'] as Map<String, dynamic>
                  : <String, dynamic>{};

      emit(LeaderboardLoaded(
        period: period,
        selectedMonth: month,
        selectedYear: year,
        leaderboard: leaderboardList,
        mySummary: mySummary,
        pointsData: pointsData,
        isRefreshing: false,
      ));
    } catch (e) {
      if (currentLoaded != null) {
        emit(currentLoaded.copyWith(isRefreshing: false));
      } else {
        emit(LeaderboardError(e.toString().replaceFirst('Exception: ', '')));
      }
    }
  }

  Future<void> _onLeaderboardPeriodChanged(
    LeaderboardPeriodChanged event,
    Emitter<LeaderboardState> emit,
  ) async {
    Map<String, dynamic>? existingPoints;
    if (state is LeaderboardLoaded) {
      existingPoints = (state as LeaderboardLoaded).pointsData;
    }

    emit(const LeaderboardLoading());

    try {
      final leaderboardData = await leaderboardRepository.getLeaderboard(
        month: event.month,
        year: event.year,
      );

      final period = leaderboardData['period']?.toString() ?? event.period;
      final rawLeaderboard = leaderboardData['leaderboard'];
      final leaderboardList =
          (rawLeaderboard is List) ? rawLeaderboard : <dynamic>[];
      final mySummary =
          (leaderboardData['my_summary'] is Map<String, dynamic>)
              ? leaderboardData['my_summary'] as Map<String, dynamic>
              : (existingPoints?['my_summary'] is Map<String, dynamic>)
                  ? existingPoints!['my_summary'] as Map<String, dynamic>
                  : <String, dynamic>{};

      emit(LeaderboardLoaded(
        period: period,
        selectedMonth: event.month,
        selectedYear: event.year,
        leaderboard: leaderboardList,
        mySummary: mySummary,
        pointsData: existingPoints,
        isRefreshing: false,
      ));
    } catch (e) {
      emit(LeaderboardError(e.toString().replaceFirst('Exception: ', '')));
    }
  }
}
