import 'package:flutter/foundation.dart';

import '../../../data/repositories/auth_repository.dart';

class LogOutViewModel extends ChangeNotifier {
  final AuthRepository _authRepository;

  LogOutViewModel({required AuthRepository authRepository})
    : _authRepository = authRepository;

  // State variables
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Clears the error message after it's been shown.
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Logs out the current user.
  Future<void> logOut() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _authRepository.logOut();
    } catch (e) {
      _errorMessage = 'Failed to log out.';
      notifyListeners();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
