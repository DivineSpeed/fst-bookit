import 'dart:async';

import '../models/user/user_model.dart';
import '../../utils/user_role_util.dart';
import 'auth_repository.dart';

/// Repository responsible for keeping the current backend profile in memory.
///
/// This repository reuses existing auth endpoints (`sync` and `auth/me`) from
/// [AuthRepository] and exposes a single source of truth for profile state.
class ProfileRepository {
  final AuthRepository _authRepository;
  late final StreamSubscription _authStateSubscription;

  final StreamController<UserModel?> _profileController =
      StreamController<UserModel?>.broadcast();

  UserModel? _currentProfile;

  ProfileRepository({required AuthRepository authRepository})
    : _authRepository = authRepository {
    _authStateSubscription = _authRepository.authState.listen((firebaseUser) {
      if (firebaseUser == null) {
        clearCurrentProfile();
      }
    });
  }

  /// Latest profile available in memory.
  UserModel? get currentProfile => _currentProfile;

  /// Current backend role (e.g. teacher, club, admin).
  String? get currentRole => _currentProfile?.role;

  /// Parsed enum value for the current backend role.
  UserRoles? get currentUserRole {
    final role = currentRole?.trim().toLowerCase();
    if (role == null || role.isEmpty) {
      return null;
    }

    for (final value in UserRoles.values) {
      if (value.name == role) {
        return value;
      }
    }

    return null;
  }

  /// Whether a non-empty role is currently available.
  bool get hasRole => (currentRole ?? '').trim().isNotEmpty;

  bool get isTeacher => currentUserRole == UserRoles.teacher;
  bool get isClub => currentUserRole == UserRoles.club;
  bool get isAdmin => currentUserRole == UserRoles.admin;

  /// Emits updates whenever current profile changes.
  Stream<UserModel?> get profileStream => _profileController.stream;

  /// Sets current profile and notifies listeners.
  void setCurrentProfile(UserModel profile) {
    _currentProfile = profile;
    _profileController.add(_currentProfile);
  }

  /// Clears in-memory profile and notifies listeners.
  void clearCurrentProfile() {
    _currentProfile = null;
    _profileController.add(_currentProfile);
  }

  /// Parses and stores profile from a successful `/auth/sync` response.
  void setProfileFromSyncResponse(UserModel profile) {
    setCurrentProfile(profile);
  }

  /// Fetches `/auth/me`, stores and returns the latest backend profile.
  Future<UserModel> refreshCurrentProfile() async {
    final data = await _authRepository.getCurrentBackendUser();
    final profile = UserModel.fromJson(data);
    setCurrentProfile(profile);
    return profile;
  }

  /// Releases stream resources when the repository is no longer needed.
  Future<void> dispose() async {
    await _authStateSubscription.cancel();
    await _profileController.close();
  }
}
