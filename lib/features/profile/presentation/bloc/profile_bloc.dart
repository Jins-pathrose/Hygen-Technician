import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/profile_repository.dart';
import 'profile_event.dart';
import 'profile_state.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final ProfileRepository profileRepository;

  ProfileBloc({required this.profileRepository}) : super(const ProfileInitial()) {
    on<ProfileFetchRequested>(_onProfileFetchRequested);
    on<ProfileRefreshRequested>(_onProfileRefreshRequested);
  }

  Future<void> _onProfileFetchRequested(
    ProfileFetchRequested event,
    Emitter<ProfileState> emit,
  ) async {
    final cached = profileRepository.getCachedProfile();
    if (cached != null && cached.isNotEmpty) {
      emit(ProfileLoaded(profileData: cached));
    } else {
      emit(const ProfileLoading());
    }

    try {
      final profile = await profileRepository.getProfile();
      emit(ProfileLoaded(profileData: profile));
    } catch (e) {
      if (state is ProfileLoaded) {
        // Keep existing loaded state on failure
      } else {
        emit(ProfileError(
          message: 'Failed to load profile. Please try again.',
          cachedData: cached,
        ));
      }
    }
  }

  Future<void> _onProfileRefreshRequested(
    ProfileRefreshRequested event,
    Emitter<ProfileState> emit,
  ) async {
    if (state is ProfileLoaded) {
      final current = state as ProfileLoaded;
      emit(current.copyWith(isRefreshing: true));
    }

    try {
      final profile = await profileRepository.getProfile();
      emit(ProfileLoaded(profileData: profile, isRefreshing: false));
    } catch (e) {
      if (state is ProfileLoaded) {
        final current = state as ProfileLoaded;
        emit(current.copyWith(isRefreshing: false));
      } else {
        emit(const ProfileError(message: 'Failed to refresh profile.'));
      }
    }
  }
}
