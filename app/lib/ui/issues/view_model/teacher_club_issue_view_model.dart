import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../data/models/issue/issue_model.dart';
import '../../../data/repositories/issue_repository.dart';

/// ViewModel for [TeacherClubIssueView].
///
/// Manages the authenticated user's own issue reports with filtering,
/// pagination, infinite scroll, and issue creation.
class TeacherClubIssueViewModel extends ChangeNotifier {
  final IssueRepository _issueRepository;

  // ── State ──────────────────────────────────────────────────────────────────

  bool _isCreating = false;
  bool _isLoadingList = false;
  bool _isLoadingMore = false;
  bool _isLoadingDetail = false;
  String? _errorMessage;
  String? _successMessage;

  List<IssueModel> _issues = [];
  IssueModel? _selectedIssue;
  IssueModel? _justCreated;

  IssueStatus? _selectedStatus;
  IssueType? _selectedType;
  String _searchQuery = '';

  int _currentPage = 1;
  int _totalPages = 1;

  // ── Getters ────────────────────────────────────────────────────────────────

  bool get isCreating => _isCreating;
  bool get isLoadingList => _isLoadingList;
  bool get isLoadingMore => _isLoadingMore;
  bool get isLoadingDetail => _isLoadingDetail;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  List<IssueModel> get issues => _issues;
  IssueModel? get selectedIssue => _selectedIssue;
  IssueModel? get justCreated => _justCreated;

  IssueStatus? get selectedStatus => _selectedStatus;
  IssueType? get selectedType => _selectedType;
  String get searchQuery => _searchQuery;
  bool get hasMore => _currentPage < _totalPages;

  TeacherClubIssueViewModel({required IssueRepository issueRepository})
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

  void clearJustCreated() {
    _justCreated = null;
    notifyListeners();
  }

  // ── Create ─────────────────────────────────────────────────────────────────

  Future<bool> createIssue({
    required String token,
    required String resourceId,
    required IssueType type,
    required String description,
    List<String> imagePaths = const [],
  }) async {
    try {
      _isCreating = true;
      _errorMessage = null;
      notifyListeners();

      final created = await _issueRepository.createIssue(
        token: token,
        resourceId: resourceId,
        type: type,
        description: description,
        imagePaths: imagePaths,
      );

      _justCreated = created;
      _successMessage = 'Issue report submitted successfully!';

      // Refresh list so the new report appears at the top.
      await _load(token: token, resetPage: true);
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
      _selectedIssue = await _issueRepository.getIssueById(
        token: token,
        id: id,
      );
    } catch (e) {
      _errorMessage = 'Failed to load issue details.';
    } finally {
      _isLoadingDetail = false;
      notifyListeners();
    }
  }

  // ── Private ────────────────────────────────────────────────────────────────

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
      final page = await _issueRepository.getMyIssues(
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