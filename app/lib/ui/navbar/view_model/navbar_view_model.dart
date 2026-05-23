import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../data/models/user/user_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/profile_repository.dart';
import '../../../utils/user_role_util.dart';

class NavBarViewModel extends ChangeNotifier {
  final AuthRepository _authRepository;
  final ProfileRepository _profileRepository;
  late final StreamSubscription<UserModel?> _profileSubscription;

  bool _isProfileLoading = false;
  bool _hasAttemptedInitialProfileLoad = false;
  String? _errorMessage;
  int _currentIndex = 0;

  NavBarViewModel({
    required AuthRepository authRepository,
    required ProfileRepository profileRepository,
  }) : _authRepository = authRepository,
       _profileRepository = profileRepository {
    _profileSubscription = _profileRepository.profileStream.listen((_) {
      notifyListeners();
    });
  }

  Stream<User?> get authState => _authRepository.authState;

  String? get profileImageUrl => _profileRepository.currentProfile?.imageURL;
  String? get profileName => _profileRepository.currentProfile?.name;
  String? get profileEmail => _profileRepository.currentProfile?.email;
  bool get isProfileLoading => _isProfileLoading;
  bool get hasAttemptedInitialProfileLoad => _hasAttemptedInitialProfileLoad;
  String? get errorMessage => _errorMessage;
  UserRoles? get role => _profileRepository.currentUserRole;
  bool get isAdmin => _profileRepository.isAdmin;
  bool get isTeacherOrClub =>
      _profileRepository.isTeacher || _profileRepository.isClub;
  int get currentIndex => _currentIndex;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void setIndex(int index) {
    _currentIndex = index;
    notifyListeners();
  }

  Future<void> ensureProfileLoaded() async {
    if (_hasAttemptedInitialProfileLoad) {
      return;
    }
    _hasAttemptedInitialProfileLoad = true;

    if (_profileRepository.currentProfile != null) {
      notifyListeners();
      return;
    }

    await refreshProfile();
  }

  Future<void> refreshProfile() async {
    try {
      _isProfileLoading = true;
      _errorMessage = null;
      notifyListeners();

      await _profileRepository.refreshCurrentProfile();
    } catch (_) {
      _errorMessage = 'Failed to load profile image.';
    } finally {
      _isProfileLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _profileSubscription.cancel();
    super.dispose();
  }
}
