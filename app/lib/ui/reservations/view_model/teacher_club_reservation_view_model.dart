import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../data/models/reservation/reservation_model.dart';
import '../../../data/repositories/reservation_repository.dart';

class TeacherClubReservationViewModel extends ChangeNotifier {
  final ReservationRepository _reservationRepository;

  // ── State ──────────────────────────────────────────────────────────────────

  bool _isCreating = false;
  bool _isLoadingList = false;
  bool _isLoadingMore = false;
  bool _isLoadingDetail = false;
  bool _isCancelling = false;
  String? _errorMessage;
  String? _successMessage;

  List<ReservationModel> _reservations = [];
  ReservationModel? _selectedReservation;
  ReservationModel? _justCreated; // la toute dernière créée → affichée en tête

  String? _selectedStatus; // filtre statut
  String _searchQuery = '';

  int _currentPage = 1;
  int _totalPages = 1;

  // ── Getters ────────────────────────────────────────────────────────────────

  bool get isCreating => _isCreating;
  bool get isLoadingList => _isLoadingList;
  bool get isLoadingMore => _isLoadingMore;
  bool get isLoadingDetail => _isLoadingDetail;
  bool get isCancelling => _isCancelling;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  List<ReservationModel> get reservations => _reservations;
  ReservationModel? get selectedReservation => _selectedReservation;
  ReservationModel? get justCreated => _justCreated;

  String? get selectedStatus => _selectedStatus;
  String get searchQuery => _searchQuery;
  bool get hasMore => _currentPage < _totalPages;

  TeacherClubReservationViewModel({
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

  void clearJustCreated() {
    _justCreated = null;
    notifyListeners();
  }

  // ── Create reservation ─────────────────────────────────────────────────────

  /// Retourne true si la création a réussi.
  Future<bool> createReservation({
    required String token,
    required String resourceId,
    required DateTime startTime,
    required DateTime endTime,
    String? purpose,
    String? section,
    String? club,
    bool isRecurring = false,
  }) async {
    try {
      _isCreating = true;
      _errorMessage = null;
      notifyListeners();

      final created = await _reservationRepository.createReservation(
        token: token,
        resourceId: resourceId,
        startTime: startTime,
        endTime: endTime,
        purpose: purpose,
        section: section,
        club: club,
        isRecurring: isRecurring,
      );

      _justCreated = created;
      _successMessage = 'Reservation submitted successfully!';

      // recharger la liste pour que la nouvelle apparaisse en tête
      await _loadReservations(token: token, resetPage: true);

      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isCreating = false;
      notifyListeners();
    }
  }

  // ── Load list ──────────────────────────────────────────────────────────────

  Future<void> loadReservations({required String token}) async {
    await _loadReservations(token: token, resetPage: true);
  }

  Future<void> refresh({required String token}) async {
    await _loadReservations(token: token, resetPage: true);
  }

  Future<void> loadMore({required String token}) async {
    if (_isLoadingMore || !hasMore) return;
    await _loadReservations(token: token, resetPage: false);
  }

  Future<void> selectStatus(String? status, {required String token}) async {
    if (_selectedStatus == status) return;
    _selectedStatus = status;
    await _loadReservations(token: token, resetPage: true);
  }

  Future<void> onSearchChanged(String query, {required String token}) async {
    _searchQuery = query;
    await _loadReservations(token: token, resetPage: true);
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

  // ── Cancel ─────────────────────────────────────────────────────────────────

  Future<bool> cancelReservation({
    required String token,
    required String id,
  }) async {
    try {
      _isCancelling = true;
      _errorMessage = null;
      notifyListeners();

      final updated = await _reservationRepository.cancelReservation(
        token: token,
        id: id,
      );

      // mettre à jour la liste locale immédiatement
      _reservations = _reservations
          .map((r) => r.id == id ? updated : r)
          .toList();

      // mettre à jour le détail si ouvert
      if (_selectedReservation?.id == id) {
        _selectedReservation = updated;
      }

      _successMessage = 'Reservation cancelled.';
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isCancelling = false;
      notifyListeners();
    }
  }

  // ── Private ────────────────────────────────────────────────────────────────

  Future<void> _loadReservations({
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
      final page = await _reservationRepository.getMyReservations(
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
