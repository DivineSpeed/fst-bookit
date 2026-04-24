import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../data/models/reservation/reservation_model.dart';
import '../../../data/repositories/profile_repository.dart';
import '../../../data/repositories/reservation_repository.dart';
import '../../../data/repositories/resources_repository.dart';

/// ViewModel for [TeacherClubHome].
///
/// Loads:
/// - The user's upcoming (approved) reservations.
/// - Pending count.
/// - Total reservation count.
class TeacherClubHomeViewModel extends ChangeNotifier {
  final ProfileRepository _profileRepository;
  final ReservationRepository _reservationRepository;
  final ResourcesRepository _resourcesRepository;

  bool _isLoading = false;
  String? _errorMessage;

  List<ReservationModel> _upcomingReservations = [];
  int _pendingCount = 0;
  int _totalReservations = 0;

  TeacherClubHomeViewModel({
    required ProfileRepository profileRepository,
    required ReservationRepository reservationRepository,
    required ResourcesRepository resourcesRepository,
  })  : _profileRepository = profileRepository,
        _reservationRepository = reservationRepository,
        _resourcesRepository = resourcesRepository;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String get userName =>
      _profileRepository.currentProfile?.name?.split(' ').first ?? 'there';

  String get userRole => _profileRepository.currentProfile?.role ?? '';

  List<ReservationModel> get upcomingReservations => _upcomingReservations;
  int get pendingCount => _pendingCount;
  int get totalReservations => _totalReservations;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> loadHome() async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final token = await _getToken();
      if (token == null) return;

      final results = await Future.wait([
        _reservationRepository.getMyReservations(
          token: token,
          status: 'approved',
          page: 1,
          limit: 5,
        ),
        _reservationRepository.getMyReservations(
          token: token,
          status: 'pending',
          page: 1,
          limit: 1,
        ),
        _reservationRepository.getMyReservations(
          token: token,
          page: 1,
          limit: 1,
        ),
      ]);

      _upcomingReservations = results[0].reservations;
      _pendingCount = results[1].totalDocs;
      _totalReservations = results[2].totalDocs;
    } catch (_) {
      _errorMessage = 'Failed to load home data.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() => loadHome();

  Future<String?> _getToken() async =>
      await FirebaseAuth.instance.currentUser?.getIdToken();
}