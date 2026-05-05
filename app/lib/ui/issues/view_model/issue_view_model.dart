import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/models/user/user_model.dart';
import '../../../data/repositories/profile_repository.dart';
import '../../../utils/user_role_util.dart';

/// Routes the Issues tab to the correct role-specific view,
/// mirroring the pattern used in [ReservationViewModel].
class IssueViewModel extends ChangeNotifier {
  final ProfileRepository _profileRepository;
  late final StreamSubscription<UserModel?> _profileSubscription;

  bool _isLoadingRole = false;
  bool _hasAttemptedInitialRoleLoad = false;
  String? _errorMessage;

  IssueViewModel({required ProfileRepository profileRepository})
      : _profileRepository = profileRepository {
    _profileSubscription = _profileRepository.profileStream.listen((_) {
      notifyListeners();
    });
  }

  bool get isLoadingRole => _isLoadingRole;
  bool get hasAttemptedInitialRoleLoad => _hasAttemptedInitialRoleLoad;
  String? get errorMessage => _errorMessage;
  UserRoles? get role => _profileRepository.currentUserRole;
  bool get isAdmin => role == UserRoles.admin;
  bool get isTeacherOrClub =>
      role == UserRoles.teacher || role == UserRoles.club;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> ensureRoleLoaded() async {
    if (_hasAttemptedInitialRoleLoad) return;
    _hasAttemptedInitialRoleLoad = true;

    if (_profileRepository.currentUserRole != null) {
      notifyListeners();
      return;
    }

    await refreshRole();
  }

  Future<void> refreshRole() async {
    try {
      _isLoadingRole = true;
      _errorMessage = null;
      notifyListeners();
      await _profileRepository.refreshCurrentProfile();
    } catch (_) {
      _errorMessage = 'Failed to load user role.';
    } finally {
      _isLoadingRole = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _profileSubscription.cancel();
    super.dispose();
  }
}