import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../data/models/issue/issue_model.dart';
import '../../../data/repositories/issue_repository.dart';

/// ViewModel for [AdminIssueView].
///
/// Manages all issue reports with filtering, pagination, status updates,
/// and deletion — admin-only operations.
///
/// Also exposes [openCountBadge] / [loadOpenCount] so the navbar badge can
/// reflect unprocessed issues without loading the full list.
class AdminIssueViewModel extends ChangeNotifier {
  final IssueRepository _issueRepository;

  // ── State ──────────────────────────────────────────────────────────────────

  bool _isLoadingList = false;
  bool _isLoadingMore = false;
  bool _isActioning = false;
  bool _isLoadingDetail = false;
  String? _errorMessage;
  String? _successMessage;

  List<IssueModel> _issues = [];
  IssueModel? _selectedIssue;

  IssueStatus? _selectedStatus;
  IssueType? _selectedType;
  String _searchQuery = '';

  int _currentPage = 1;
  int _totalPages = 1;

  /// Standalone open-issue count for the navbar badge.
  /// Loaded once at shell mount via [loadOpenCount]; decremented locally
  /// whenever the admin resolves/dismisses/deletes an open issue.
  int _openCountBadge = 0;

  // ── Getters ────────────────────────────────────────────────────────────────

  bool get isLoadingList => _isLoadingList;
  bool get isLoadingMore => _isLoadingMore;
  bool get isActioning => _isActioning;
  bool get isLoadingDetail => _isLoadingDetail;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  List<IssueModel> get issues => _issues;
  IssueModel? get selectedIssue => _selectedIssue;

  IssueStatus? get selectedStatus => _selectedStatus;
  IssueType? get selectedType => _selectedType;
  String get searchQuery => _searchQuery;
  bool get hasMore => _currentPage < _totalPages;

  /// Derived from the currently loaded list page (used in-screen).
  int get openCount =>
      _issues.where((i) => i.status == IssueStatus.open).length;

  /// Used by the navbar badge — reflects actual server total, not just page.
  int get openCountBadge => _openCountBadge;

  AdminIssueViewModel({required IssueRepository issueRepository})
      : _issueRepository = issueRepository;

  // ── Public API ─────────────────────────────────────────────────────────────

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void clearSuccess() {
    _successMessage = null;
    notifyListeners();
  }

  /// Lightweight call that fetches only the open count for the navbar badge.
  /// Uses limit=1 — we only need [totalDocs] from the pagination envelope.
  Future<void> loadOpenCount({required String token}) async {
    try {
      final page = await _issueRepository.getAllIssues(
        token: token,
        status: IssueStatus.open,
        page: 1,
        limit: 1,
      );
      _openCountBadge = page.totalDocs;
      notifyListeners();
    } catch (_) {
      // Badge failure is silent.
    }
  }

  // ── Load list ──────────────────────────────────────────────────────────────

  Future<void> loadIssues({required String token}) async {
    await _load(token: token, resetPage: true);
  }

  Future<void> refresh({required String token}) async {
    await _load(token: token, resetPage: true);
  }

  Future<void> loadMore({required String token}) async {
    if (_isLoadingMore || !hasMore) return;
    await _load(token: token, resetPage: false);
  }

  Future<void> selectStatus(IssueStatus? status,
      {required String token}) async {
    if (_selectedStatus == status) return;
    _selectedStatus = status;
    await _load(token: token, resetPage: true);
  }

  Future<void> selectType(IssueType? type, {required String token}) async {
    if (_selectedType == type) return;
    _selectedType = type;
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
      _selectedIssue =
          await _issueRepository.getIssueById(token: token, id: id);
    } catch (e) {
      _errorMessage = 'Failed to load issue details.';
    } finally {
      _isLoadingDetail = false;
      notifyListeners();
    }
  }

  // ── Update status ──────────────────────────────────────────────────────────

  Future<bool> updateStatus({
    required String token,
    required String id,
    required IssueStatus status,
  }) async {
    try {
      _isActioning = true;
      _errorMessage = null;
      notifyListeners();

      final updated = await _issueRepository.updateIssueStatus(
        token: token,
        id: id,
        status: status,
      );

      _updateLocalIssue(updated);

      // Decrement badge when an open issue is moved to any other status.
      if (status != IssueStatus.open && _openCountBadge > 0) {
        _openCountBadge--;
      }

      _successMessage = 'Status updated to "${status.label}"';
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isActioning = false;
      notifyListeners();
    }
  }

  // ── Delete ─────────────────────────────────────────────────────────────────

  Future<bool> deleteIssue({
    required String token,
    required String id,
  }) async {
    try {
      _isActioning = true;
      _errorMessage = null;
      notifyListeners();

      final wasOpen =
          _issues.any((i) => i.id == id && i.status == IssueStatus.open);

      await _issueRepository.deleteIssue(token: token, id: id);
      _issues = _issues.where((i) => i.id != id).toList();
      if (_selectedIssue?.id == id) _selectedIssue = null;
      if (wasOpen && _openCountBadge > 0) _openCountBadge--;

      _successMessage = 'Issue report deleted.';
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

  void _updateLocalIssue(IssueModel updated) {
    _issues =
        _issues.map((i) => i.id == updated.id ? updated : i).toList();
    if (_selectedIssue?.id == updated.id) _selectedIssue = updated;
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
      final page = await _issueRepository.getAllIssues(
        token: token,
        status: _selectedStatus,
        type: _selectedType,
        search: _searchQuery.isEmpty ? null : _searchQuery,
        page: _currentPage,
      );

      if (resetPage) {
        _issues = page.issues;
      } else {
        _issues = [..._issues, ...page.issues];
      }
      _totalPages = page.totalPages;
    } catch (e) {
      if (!resetPage) _currentPage--;
      _errorMessage = 'Failed to load issue reports.';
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