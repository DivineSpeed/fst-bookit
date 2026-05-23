import 'package:flutter/material.dart';

import '../../../data/models/student/student_model.dart';
import '../../../data/repositories/student_repository.dart';

/// ViewModel for managing students and bulk upload operations.
class StudentsViewModel extends ChangeNotifier {
  /// Repository providing student API operations.
  final StudentRepository _studentRepository;

  StudentsViewModel({required StudentRepository studentRepository})
    : _studentRepository = studentRepository;

  static const int _pageSize = 20;

  final List<Student> _students = [];
  int _currentPage = 1;
  int _totalPages = 1;
  bool _isLoading = false;
  String? _errorMessage;
  bool _operationCompleted = false;

  String? _activeSectionFilter;
  String? _activeClubFilter;
  String _activeSearchQuery = '';

  StudentUploadResult? _lastUploadResult;

  final List<String> _sections = [];
  final List<String> _clubs = [];
  bool _isLoadingSections = false;
  bool _isLoadingClubs = false;

  /// Currently loaded students list.
  List<Student> get students => List.unmodifiable(_students);

  /// Current pagination page.
  int get currentPage => _currentPage;

  /// Total pages available for current query.
  int get totalPages => _totalPages;

  /// Whether list operation is running.
  bool get isLoading => _isLoading;

  /// Last error message, if any.
  String? get errorMessage => _errorMessage;

  /// Whether the latest mutation operation completed successfully.
  bool get operationCompleted => _operationCompleted;

  /// Active section filter.
  String? get activeSectionFilter => _activeSectionFilter;

  /// Active club filter.
  String? get activeClubFilter => _activeClubFilter;

  /// Active search query.
  String get activeSearchQuery => _activeSearchQuery;

  /// Last upload result, including summary and row-level errors.
  StudentUploadResult? get lastUploadResult => _lastUploadResult;

  /// Available section filters.
  List<String> get sections => List.unmodifiable(_sections);

  /// Available club filters.
  List<String> get clubs => List.unmodifiable(_clubs);

  /// Whether sections are being loaded.
  bool get isLoadingSections => _isLoadingSections;

  /// Whether clubs are being loaded.
  bool get isLoadingClubs => _isLoadingClubs;

  /// Fetches paginated students.
  Future<void> fetchStudents({
    int page = 1,
    String? section,
    String? club,
    String? searchQuery,
    String? sort,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      _activeSectionFilter = section ?? _activeSectionFilter;
      _activeClubFilter = club ?? _activeClubFilter;
      _activeSearchQuery = (searchQuery ?? _activeSearchQuery).trim();

      final response = await _studentRepository.getStudents(
        page: page,
        limit: _pageSize,
        section: _activeSectionFilter,
        club: _activeClubFilter,
        search: _activeSearchQuery.isEmpty ? null : _activeSearchQuery,
        sort: sort,
      );

      _students
        ..clear()
        ..addAll(response.data);
      _currentPage = response.pagination.page;
      _totalPages = response.pagination.totalPages;
    } catch (_) {
      _errorMessage = 'Failed to load students. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Fetches available student sections for filters.
  Future<void> fetchSections() async {
    try {
      _isLoadingSections = true;
      notifyListeners();

      final response = await _studentRepository.getSections();
      _sections
        ..clear()
        ..addAll(response);
    } catch (_) {
      // Keep existing sections list on failure.
    } finally {
      _isLoadingSections = false;
      notifyListeners();
    }
  }

  /// Fetches available student clubs for filters.
  Future<void> fetchClubs() async {
    try {
      _isLoadingClubs = true;
      notifyListeners();

      final response = await _studentRepository.getClubs();
      _clubs
        ..clear()
        ..addAll(response);
    } catch (_) {
      // Keep existing clubs list on failure.
    } finally {
      _isLoadingClubs = false;
      notifyListeners();
    }
  }

  /// Loads the next page if available.
  Future<void> nextPage() async {
    if (_currentPage < _totalPages) {
      await fetchStudents(page: _currentPage + 1);
    }
  }

  /// Loads the previous page if available.
  Future<void> previousPage() async {
    if (_currentPage > 1) {
      await fetchStudents(page: _currentPage - 1);
    }
  }

  /// Uploads a CSV file and refreshes the first page after successful upload.
  Future<StudentUploadResult> uploadStudentsCsv({
    required String filePath,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      _operationCompleted = false;
      notifyListeners();

      final result = await _studentRepository.uploadStudentsCsv(
        filePath: filePath,
      );

      _lastUploadResult = result;
      if (!result.success) {
        _errorMessage = result.message;
        return result;
      }

      _operationCompleted = true;
      await fetchStudents(page: 1);
      return result;
    } catch (_) {
      const fallback = StudentUploadResult(
        success: false,
        summary: StudentUploadSummary(
          total: 0,
          inserted: 0,
          updated: 0,
          failed: 0,
        ),
        errors: [],
        message: 'Failed to upload students. Please try again.',
      );
      _lastUploadResult = fallback;
      _errorMessage = fallback.message;
      return fallback;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Deletes one student and refreshes current page on success.
  Future<bool> deleteStudent(String studentId) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      _operationCompleted = false;
      notifyListeners();

      final deleted = await _studentRepository.deleteStudent(studentId);
      if (!deleted) {
        _errorMessage = 'Failed to delete student. Please try again.';
        return false;
      }

      _operationCompleted = true;
      await fetchStudents(page: _currentPage);
      return true;
    } catch (_) {
      _errorMessage = 'Failed to delete student. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Deletes all students by section and refreshes first page.
  Future<bool> deleteStudentsBySection(String section) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      _operationCompleted = false;
      notifyListeners();

      final deleted = await _studentRepository.deleteStudentsBySection(section);
      if (!deleted) {
        _errorMessage = 'Failed to delete section students. Please try again.';
        return false;
      }

      _operationCompleted = true;
      await fetchStudents(page: 1);
      return true;
    } catch (_) {
      _errorMessage = 'Failed to delete section students. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Deletes all students. Requires explicit backend confirmation.
  Future<bool> deleteAllStudents() async {
    try {
      _isLoading = true;
      _errorMessage = null;
      _operationCompleted = false;
      notifyListeners();

      final deleted = await _studentRepository.deleteAllStudents(confirm: true);
      if (!deleted) {
        _errorMessage = 'Failed to delete all students. Please try again.';
        return false;
      }

      _operationCompleted = true;
      await fetchStudents(page: 1);
      return true;
    } catch (_) {
      _errorMessage = 'Failed to delete all students. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Clears the current error message.
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Resets operation completed marker once consumed by UI.
  void consumeOperationCompleted() {
    _operationCompleted = false;
    notifyListeners();
  }
}
