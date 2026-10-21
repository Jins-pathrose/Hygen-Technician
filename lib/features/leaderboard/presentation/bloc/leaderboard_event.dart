import 'package:equatable/equatable.dart';

abstract class LeaderboardEvent extends Equatable {
  const LeaderboardEvent();

  @override
  List<Object?> get props => [];
}

class LeaderboardFetchRequested extends LeaderboardEvent {
  final int? month;
  final int? year;

  const LeaderboardFetchRequested({this.month, this.year});

  @override
  List<Object?> get props => [month, year];
}

class LeaderboardRefreshRequested extends LeaderboardEvent {
  const LeaderboardRefreshRequested();
}

class LeaderboardPeriodChanged extends LeaderboardEvent {
  final String period;
  final int? month;
  final int? year;

  const LeaderboardPeriodChanged({
    required this.period,
    this.month,
    this.year,
  });

  @override
  List<Object?> get props => [period, month, year];
}
