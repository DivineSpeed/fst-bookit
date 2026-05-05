import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../data/models/reservation/reservation_model.dart';
import '../../../data/repositories/profile_repository.dart';
import '../../../data/repositories/reservation_repository.dart';

/// ViewModel for [AdminHome].
///
/// Loads dashboard stats and the list of pending reservations
/// sorted by submission date (oldest first → most urgent).
class AdminHomeViewModel extends ChangeNotifier {
  final ProfileRepository _profileRepository;
  final ReservationRepository _reservationRepository;

  bool _isLoading = false;
  String? _errorMessage;

  /// Pending reservations sorted by createdAt ascending (oldest first).
  List<ReservationModel> _pendingReservations = [];

  int _totalReservations = 0;
  int _pendingCount = 0;
  int _approvedCount = 0;
  int _rejectedCount = 0;

  AdminHomeViewModel({
    required ProfileRepository profileRepository,
    required ReservationRepository reservationRepository,
  })  : _profileRepository = profileRepository,
        _reservationRepository = reservationRepository;

  // ── Getters ────────────────────────────────────────────────────────────────

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String get adminName => _profileRepository.currentProfile?.name ?? 'Admin';

  List<ReservationModel> get pendingReservations => _pendingReservations;

  int get totalReservations => _totalReservations;
  int get pendingCount => _pendingCount;
  int get approvedCount => _approvedCount;
  int get rejectedCount => _rejectedCount;

  // ── Public API ─────────────────────────────────────────────────────────────

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> loadDashboard() async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final token = await _getToken();
      if (token == null) return;

      // Run all requests concurrently
      final results = await Future.wait([
        _reservationRepository.getAllReservations(
          token: token,
          status: 'pending',
          page: 1,
          limit: 20,
        ),
        _reservationRepository.getAllReservations(
          token: token,
          page: 1,
          limit: 1,
        ),
        _reservationRepository.getAllReservations(
          token: token,
          status: 'approved',
          page: 1,
          limit: 1,
        ),
        _reservationRepository.getAllReservations(
          token: token,
          status: 'rejected',
          page: 1,
          limit: 1,
        ),
      ]);

      final pendingPage = results[0];
      // Sort oldest submission first (most urgent at top)
      _pendingReservations = [...pendingPage.reservations]..sort((a, b) {
          final aTime = a.createdAt ?? a.startTime;
          final bTime = b.createdAt ?? b.startTime;
          return aTime.compareTo(bTime);
        });

      _pendingCount = pendingPage.totalDocs;
      _totalReservations = results[1].totalDocs;
      _approvedCount = results[2].totalDocs;
      _rejectedCount = results[3].totalDocs;
    } catch (_) {
      _errorMessage = 'Failed to load dashboard.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() => loadDashboard();

  Future<String?> _getToken() async =>
      await FirebaseAuth.instance.currentUser?.getIdToken();
}