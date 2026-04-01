import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/models/user/user_model.dart';
import '../../../data/repositories/profile_repository.dart';

class ProfileViewModel extends ChangeNotifier {
  final ProfileRepository _profileRepository;
  late final StreamSubscription<UserModel?> _profileSubscription;

  bool _isLoading = false;
  String? _errorMessage;
  UserModel? _profile;

  ProfileViewModel({required ProfileRepository profileRepository})
    : _profileRepository = profileRepository {
    _profile = _profileRepository.currentProfile;
    _profileSubscription = _profileRepository.profileStream.listen((profile) {
      _profile = profile;
      notifyListeners();
    });
  }

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  UserModel? get profile => _profile;
  bool get hasProfile => _profile != null;
  String? get role => _profileRepository.currentRole;
  bool get hasRole => _profileRepository.hasRole;
  bool get isTeacher => _profileRepository.isTeacher;
  bool get isClub => _profileRepository.isClub;
  bool get isAdmin => _profileRepository.isAdmin;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Loads profile using in-memory data first.
  ///
  /// This avoids calling `/auth/me` right after login/signup when the profile
  /// has already been set from `/auth/sync` or `/auth/me`.
  Future<void> loadProfile({bool forceRefresh = false}) async {
    if (!forceRefresh && _profile != null) {
      return;
    }

    await refreshProfile();
  }

  /// Refreshes and stores latest backend profile in repository state.
  Future<void> refreshProfile() async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final user = await _profileRepository.refreshCurrentProfile();
      _profile = user;
    } catch (_) {
      _errorMessage = 'Failed to load profile. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _profileSubscription.cancel();
    super.dispose();
  }
}
