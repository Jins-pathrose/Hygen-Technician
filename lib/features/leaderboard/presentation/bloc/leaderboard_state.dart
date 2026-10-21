import 'package:equatable/equatable.dart';

abstract class LeaderboardState extends Equatable {
  const LeaderboardState();

  @override
  List<Object?> get props => [];
}

class LeaderboardInitial extends LeaderboardState {
  const LeaderboardInitial();
}

class LeaderboardLoading extends LeaderboardState {
  const LeaderboardLoading();
}

class LeaderboardLoaded extends LeaderboardState {
  final String period;
  final int? selectedMonth;
  final int? selectedYear;
  final List<dynamic> leaderboard;
  final Map<String, dynamic> mySummary;
  final Map<String, dynamic>? pointsData;
  final bool isRefreshing;

  const LeaderboardLoaded({
    required this.period,
    this.selectedMonth,
    this.selectedYear,
    required this.leaderboard,
    required this.mySummary,
    this.pointsData,
    this.isRefreshing = false,
  });

  LeaderboardLoaded copyWith({
    String? period,
    int? selectedMonth,
    int? selectedYear,
    List<dynamic>? leaderboard,
    Map<String, dynamic>? mySummary,
    Map<String, dynamic>? pointsData,
    bool? isRefreshing,
  }) {
    return LeaderboardLoaded(
      period: period ?? this.period,
      selectedMonth: selectedMonth ?? this.selectedMonth,
      selectedYear: selectedYear ?? this.selectedYear,
      leaderboard: leaderboard ?? this.leaderboard,
      mySummary: mySummary ?? this.mySummary,
      pointsData: pointsData ?? this.pointsData,
      isRefreshing: isRefreshing ?? this.isRefreshing,
    );
  }

  @override
  List<Object?> get props => [
        period,
        selectedMonth,
        selectedYear,
        leaderboard,
        mySummary,
        pointsData,
        isRefreshing,
      ];
}

class LeaderboardError extends LeaderboardState {
  final String message;

  const LeaderboardError(this.message);

  @override
  List<Object?> get props => [message];
}
