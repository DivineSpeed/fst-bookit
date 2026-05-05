import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../data/models/reservation/reservation_model.dart';
import '../../../data/repositories/reservation_repository.dart';

/// ViewModel for [AdminReservationView].
///
/// Manages the full list of reservations (all users) with filtering,
/// and handles approve / reject actions with admin note.
///
/// Follows the same ChangeNotifier + Repository pattern as other ViewModels.
class AdminReservationViewModel extends ChangeNotifier {
  final ReservationRepository _reservationRepository;

  // ── State ──────────────────────────────────────────────────────────────────

  bool _isLoadingList = false;
  bool _isLoadingMore = false;
  bool _isActioning = false; // approve or reject in progress
  bool _isLoadingDetail = false;
  String? _errorMessage;
  String? _successMessage;

  List<ReservationModel> _reservations = [];
  ReservationModel? _selectedReservation;

  String? _selectedStatus;
  String _searchQuery = '';

  int _currentPage = 1;
  int _totalPages = 1;

  // ── Getters ────────────────────────────────────────────────────────────────

  bool get isLoadingList => _isLoadingList;
  bool get isLoadingMore => _isLoadingMore;
  bool get isActioning => _isActioning;
  bool get isLoadingDetail => _isLoadingDetail;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  List<ReservationModel> get reservations => _reservations;
  ReservationModel? get selectedReservation => _selectedReservation;

  String? get selectedStatus => _selectedStatus;
  String get searchQuery => _searchQuery;
  bool get hasMore => _currentPage < _totalPages;

  // count badges
  int get pendingCount =>
      _reservations.where((r) => r.status == 'pending').length;

  AdminReservationViewModel({
    required ReservationRepository reservationRepository,
  }) : _reservationRepository = reservationRepository;

  // ── Public API ─────────────────────────────────────────────────────────────

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void clearSuccess() {
    _successMessage = null;
    notifyListeners();
  }

  Future<void> loadReservations({required String token}) async {
    await _load(token: token, resetPage: true);
  }

  Future<void> refresh({required String token}) async {
    await _load(token: token, resetPage: true);
  }

  Future<void> loadMore({required String token}) async {
    if (_isLoadingMore || !hasMore) return;
    await _load(token: token, resetPage: false);
  }

  Future<void> selectStatus(String? status, {required String token}) async {
    if (_selectedStatus == status) return;
    _selectedStatus = status;
    await _load(token: token, resetPage: true);
  }

  Future<void> onSearchChanged(String query, {required String token}) async {
    _searchQuery = query;
    await _load(token: token, resetPage: true);
  }

  // ── Load detail ────────────────────────────────────────────────────────────

  Future<void> loadDetail({
    required String token,
    required String id,
  }) async {
    try {
      _isLoadingDetail = true;
      _errorMessage = null;
      notifyListeners();
      _selectedReservation = await _reservationRepository.getReservationById(
        token: token,
        id: id,
      );
    } catch (e) {
      _errorMessage = 'Failed to load reservation details.';
    } finally {
      _isLoadingDetail = false;
      notifyListeners();
    }
  }

  // ── Approve ────────────────────────────────────────────────────────────────

  Future<bool> approveReservation({
    required String token,
    required String id,
    String? adminNote,
  }) async {
    try {
      _isActioning = true;
      _errorMessage = null;
      notifyListeners();

      final updated = await _reservationRepository.approveReservation(
        token: token,
        id: id,
        adminNote: adminNote,
      );

      _updateLocalReservation(updated);
      _successMessage = 'Reservation approved ✅';
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isActioning = false;
      notifyListeners();
    }
  }

  // ── Reject ─────────────────────────────────────────────────────────────────

  Future<bool> rejectReservation({
    required String token,
    required String id,
    required String adminNote,
  }) async {
    try {
      _isActioning = true;
      _errorMessage = null;
      notifyListeners();

      final updated = await _reservationRepository.rejectReservation(
        token: token,
        id: id,
        adminNote: adminNote,
      );

      _updateLocalReservation(updated);
      _successMessage = 'Reservation rejected.';
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isActioning = false;
      notifyListeners();
    }
  }

  // ── Private ────────────────────────────────────────────────────────────────

  void _updateLocalReservation(ReservationModel updated) {
    _reservations = _reservations
        .map((r) => r.id == updated.id ? updated : r)
        .toList();
    if (_selectedReservation?.id == updated.id) {
      _selectedReservation = updated;
    }
  }

  Future<void> _load({
    required String token,
    required bool resetPage,
  }) async {
    if (resetPage) {
      _currentPage = 1;
      _isLoadingList = true;
    } else {
      _currentPage++;
      _isLoadingMore = true;
    }
    _errorMessage = null;
    notifyListeners();

    try {
      final page = await _reservationRepository.getAllReservations(
        token: token,
        status: _selectedStatus,
        search: _searchQuery.isEmpty ? null : _searchQuery,
        page: _currentPage,
      );

      if (resetPage) {
        _reservations = page.reservations;
      } else {
        _reservations = [..._reservations, ...page.reservations];
      }
      _totalPages = page.totalPages;
    } catch (e) {
      if (!resetPage) _currentPage--;
      _errorMessage = 'Failed to load reservations.';
    } finally {
      _isLoadingList = false;
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  static Future<String?> getToken() async {
    return await FirebaseAuth.instance.currentUser?.getIdToken();
  }
}