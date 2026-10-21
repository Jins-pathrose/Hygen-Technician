import 'package:equatable/equatable.dart';

abstract class HomeEvent extends Equatable {
  const HomeEvent();

  @override
  List<Object?> get props => [];
}

class HomeFetchRequested extends HomeEvent {
  const HomeFetchRequested();
}

class HomeRefreshRequested extends HomeEvent {
  const HomeRefreshRequested();
}

class HomeDateSelected extends HomeEvent {
  final DateTime date;

  const HomeDateSelected(this.date);

  @override
  List<Object?> get props => [date];
}
