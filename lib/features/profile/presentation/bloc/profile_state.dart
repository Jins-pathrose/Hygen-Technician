import 'package:equatable/equatable.dart';

abstract class ProfileState extends Equatable {
  const ProfileState();

  @override
  List<Object?> get props => [];
}

class ProfileInitial extends ProfileState {
  const ProfileInitial();
}

class ProfileLoading extends ProfileState {
  const ProfileLoading();
}

class ProfileLoaded extends ProfileState {
  final Map<String, dynamic> profileData;
  final bool isRefreshing;

  const ProfileLoaded({
    required this.profileData,
    this.isRefreshing = false,
  });

  ProfileLoaded copyWith({
    Map<String, dynamic>? profileData,
    bool? isRefreshing,
  }) {
    return ProfileLoaded(
      profileData: profileData ?? this.profileData,
      isRefreshing: isRefreshing ?? this.isRefreshing,
    );
  }

  @override
  List<Object?> get props => [profileData, isRefreshing];
}

class ProfileError extends ProfileState {
  final String message;
  final Map<String, dynamic>? cachedData;

  const ProfileError({
    required this.message,
    this.cachedData,
  });

  @override
  List<Object?> get props => [message, cachedData];
}
