import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../data/models/resource/resource_model.dart';
import '../../../data/models/resource_type/resource_type_model.dart';
import '../../../data/repositories/resources_repository.dart';

class ResourcesViewModel extends ChangeNotifier {
  final ResourcesRepository _resourcesRepository;

  // ── State ──────────────────────────────────────────────────────────────────

  bool _isLoadingTypes = false;
  bool _isLoadingResources = false;
  bool _isLoadingMore = false;
  bool _isLoadingDetail = false;
  String? _errorMessage;

  List<ResourceTypeModel> _resourceTypes = [];
  List<ResourceModel> _resources = [];
  ResourceModel? _selectedResource;

  // Filters
  String? _selectedTypeId;
  String? _selectedStatus;
  String _searchQuery = '';
  DateTime? _selectedDate;
  double _minCapacity = 0;
  double _maxCapacity = 100;

  int _currentPage = 1;
  int _totalPages = 1;

  // ── Getters ────────────────────────────────────────────────────────────────

  bool get isLoadingTypes => _isLoadingTypes;
  bool get isLoadingResources => _isLoadingResources;
  bool get isLoadingMore => _isLoadingMore;
  bool get isLoadingDetail => _isLoadingDetail;
  String? get errorMessage => _errorMessage;

  List<ResourceTypeModel> get resourceTypes => _resourceTypes;
  List<ResourceModel> get resources => _resources;
  ResourceModel? get selectedResource => _selectedResource;

  String? get selectedTypeId => _selectedTypeId;
  String? get selectedStatus => _selectedStatus;
  String get searchQuery => _searchQuery;
  DateTime? get selectedDate => _selectedDate;
  double get minCapacity => _minCapacity;
  double get maxCapacity => _maxCapacity;

  bool get hasMore => _currentPage < _totalPages;
  bool get hasCapacityFilter => _minCapacity > 0 || _maxCapacity < 100;
  bool get hasDateFilter => _selectedDate != null;

  ResourcesViewModel({required ResourcesRepository resourcesRepository})
      : _resourcesRepository = resourcesRepository;

  // ── Public API ─────────────────────────────────────────────────────────────

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> init({required String token}) async {
    await _loadResourceTypes(token: token);
    await _loadResources(token: token, resetPage: true);
  }

  Future<void> selectType(String? typeId, {required String token}) async {
    if (_selectedTypeId == typeId) return;
    _selectedTypeId = typeId;
    await _loadResources(token: token, resetPage: true);
  }

  Future<void> selectStatus(String? status, {required String token}) async {
    if (_selectedStatus == status) return;
    _selectedStatus = status;
    await _loadResources(token: token, resetPage: true);
  }

  Future<void> onSearchChanged(String query, {required String token}) async {
    _searchQuery = query;
    await _loadResources(token: token, resetPage: true);
  }

  /// Met à jour la date sélectionnée pour filtrer la disponibilité.
  /// Passe null pour effacer le filtre date.
  Future<void> selectDate(DateTime? date, {required String token}) async {
    _selectedDate = date;
    // Si une date est sélectionnée, on force le statut "available"
    if (date != null && _selectedStatus != 'available') {
      _selectedStatus = 'available';
    }
    await _loadResources(token: token, resetPage: true);
  }

  /// Met à jour la plage de capacité (range slider).
  Future<void> updateCapacityRange({
    required double min,
    required double max,
    required String token,
  }) async {
    _minCapacity = min;
    _maxCapacity = max;
    await _loadResources(token: token, resetPage: true);
  }

  /// Réinitialise tous les filtres.
  Future<void> clearAllFilters({required String token}) async {
    _selectedTypeId = null;
    _selectedStatus = null;
    _searchQuery = '';
    _selectedDate = null;
    _minCapacity = 0;
    _maxCapacity = 100;
    await _loadResources(token: token, resetPage: true);
  }

  Future<void> loadMore({required String token}) async {
    if (_isLoadingMore || !hasMore) return;
    await _loadResources(token: token, resetPage: false);
  }

  Future<void> refresh({required String token}) async {
    await _loadResources(token: token, resetPage: true);
  }

  /// Charge les détails complets d'une ressource (pour la page détail).
  Future<void> loadResourceDetail({
    required String token,
    required String resourceId,
  }) async {
    try {
      _isLoadingDetail = true;
      _errorMessage = null;
      notifyListeners();
      _selectedResource = await _resourcesRepository.getResourceById(
        token: token,
        id: resourceId,
      );
    } catch (e) {
      _errorMessage = 'Failed to load resource details.';
    } finally {
      _isLoadingDetail = false;
      notifyListeners();
    }
  }

  // ── Private ────────────────────────────────────────────────────────────────

  Future<void> _loadResourceTypes({required String token}) async {
    try {
      _isLoadingTypes = true;
      _errorMessage = null;
      notifyListeners();
      _resourceTypes = await _resourcesRepository.getResourceTypes(
        token: token,
      );
    } catch (e) {
      _errorMessage = 'Failed to load categories.';
    } finally {
      _isLoadingTypes = false;
      notifyListeners();
    }
  }

  Future<void> _loadResources({
    required String token,
    required bool resetPage,
  }) async {
    if (resetPage) {
      _currentPage = 1;
      _isLoadingResources = true;
    } else {
      _currentPage++;
      _isLoadingMore = true;
    }
    _errorMessage = null;
    notifyListeners();

    try {
      // Capacity: n'envoyer que si l'utilisateur a bougé les curseurs
      final int? minCap = _minCapacity > 0 ? _minCapacity.round() : null;
      final int? maxCap = _maxCapacity < 100 ? _maxCapacity.round() : null;

      final page = await _resourcesRepository.getResources(
        token: token,
        resourceTypeId: _selectedTypeId,
        status: _selectedStatus,
        search: _searchQuery.isEmpty ? null : _searchQuery,
        minCapacity: minCap,
        maxCapacity: maxCap,
        page: _currentPage,
      );

      if (resetPage) {
        _resources = page.resources;
      } else {
        _resources = [..._resources, ...page.resources];
      }
      _totalPages = page.totalPages;
    } catch (e) {
      if (!resetPage) _currentPage--;
      _errorMessage = 'Failed to load resources.';
    } finally {
      _isLoadingResources = false;
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  static Future<String?> getToken() async {
    return await FirebaseAuth.instance.currentUser?.getIdToken();
  }
}