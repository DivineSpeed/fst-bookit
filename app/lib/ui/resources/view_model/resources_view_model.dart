import 'dart:async';

import 'package:flutter/material.dart';

import '../../../data/models/paginated_response.dart';
import '../../../data/models/resource/resource_operation_result.dart';
import '../../../data/models/resource/resource_model.dart';
import '../../../data/repositories/profile_repository.dart';
import '../../../data/repositories/resource_repository.dart';
import '../../../utils/user_role_util.dart';

/// ViewModel for managing resources with pagination and query-aware caching.
class ResourcesViewModel extends ChangeNotifier {
  /// Repository providing resource CRUD operations.
  final ResourceRepository _resourceRepository;
  final ProfileRepository _profileRepository;
  late final StreamSubscription _profileSubscription;

  ResourcesViewModel({
    required ResourceRepository resourceRepository,
    required ProfileRepository profileRepository,
  }) : _resourceRepository = resourceRepository,
       _profileRepository = profileRepository {
    _profileSubscription = _profileRepository.profileStream.listen((_) {
      notifyListeners();
    });
  }

  /// Default page size for API requests.
  static const int _pageSize = 5;

  /// Cache of fetched pages grouped by normalized search query.
  final Map<String, Map<int, _CachedResourcePage>> _pageCache = {};

  /// Currently displayed resources.
  final List<ResourceModel> _resources = [];

  /// Current page number in the paginated list.
  int _currentPage = 1;

  /// Total pages available from backend pagination.
  int _totalPages = 1;

  /// Indicates whether a request is currently running.
  bool _isLoading = false;

  /// Last user-facing error message emitted by this view model.
  String? _errorMessage;

  /// Completion flag used by UI to react once to successful operations.
  bool _operationCompleted = false;

  /// Active normalized search query used for list fetches.
  String _activeSearchQuery = '';

  /// Exposes immutable copy of current resource list.
  List<ResourceModel> get resources => List.unmodifiable(_resources);

  /// Compatibility alias for legacy naming in in-progress views.
  List<ResourceModel> get resourceTypes => resources;

  /// Current page index in pagination.
  int get currentPage => _currentPage;

  /// Total available pages in pagination.
  int get totalPages => _totalPages;

  /// Whether a next page can be fetched.
  bool get hasNextPage => _currentPage < _totalPages;

  /// Whether a previous page can be fetched.
  bool get hasPreviousPage => _currentPage > 1;

  /// Whether asynchronous work is in progress.
  bool get isLoading => _isLoading;

  /// Last error message, if any.
  String? get errorMessage => _errorMessage;

  /// Whether the latest operation completed successfully.
  bool get operationCompleted => _operationCompleted;

  /// Current search query used by the list endpoint.
  String get activeSearchQuery => _activeSearchQuery;

  /// Current backend role string (e.g. admin, teacher, club).
  String? get currentRole => _profileRepository.currentRole;

  /// Current parsed role enum from profile repository.
  UserRoles? get currentUserRole => _profileRepository.currentUserRole;

  /// Whether current user has admin role.
  bool get isAdmin => _profileRepository.isAdmin;

  /// Fetches resources for the given [page].
  ///
  /// Returns cached data when available unless [forceRefresh] is true.
  Future<void> fetchResources({
    int page = 1,
    bool forceRefresh = false,
    String? searchQuery,
    ResourceStatus? status,
    String? resourceTypeId,
    String? sort,
  }) async {
    final normalizedSearch = (searchQuery ?? _activeSearchQuery)
        .trim()
        .toLowerCase();
    _activeSearchQuery = normalizedSearch;

    final cacheKey = _composeCacheKey(
      search: normalizedSearch,
      status: status,
      resourceTypeId: resourceTypeId,
      sort: sort,
    );
    final queryCache = _pageCache[cacheKey];

    if (!forceRefresh && queryCache != null && queryCache.containsKey(page)) {
      final cachedPage = queryCache[page]!;
      _resources
        ..clear()
        ..addAll(cachedPage.items);
      _currentPage = page;
      _totalPages = cachedPage.totalPages;
      notifyListeners();
      return;
    }

    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final PaginatedResponse<ResourceModel> response =
          await _resourceRepository.getResources(
            page: page,
            limit: _pageSize,
            status: status?.apiValue,
            resourceType: resourceTypeId,
            sort: sort,
            search: normalizedSearch.isEmpty ? null : normalizedSearch,
          );

      final updatedQueryCache = _pageCache.putIfAbsent(cacheKey, () => {});
      updatedQueryCache[page] = _CachedResourcePage(
        items: List.unmodifiable(response.data),
        totalPages: response.pagination.totalPages,
      );

      _resources
        ..clear()
        ..addAll(response.data);
      _currentPage = response.pagination.page;
      _totalPages = response.pagination.totalPages;
    } catch (_) {
      _errorMessage = 'Failed to load resources. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Backward-compatible alias for views still using type-oriented naming.
  Future<void> fetchResourceTypes({
    int page = 1,
    bool forceRefresh = false,
    String? searchQuery,
  }) {
    return fetchResources(
      page: page,
      forceRefresh: forceRefresh,
      searchQuery: searchQuery,
    );
  }

  /// Loads next page when available.
  Future<void> nextPage() async {
    if (hasNextPage) {
      await fetchResources(page: _currentPage + 1);
    }
  }

  /// Loads previous page when available.
  Future<void> previousPage() async {
    if (hasPreviousPage) {
      await fetchResources(page: _currentPage - 1);
    }
  }

  /// Clears all cached pages.
  void invalidateCache() {
    _pageCache.clear();
  }

  /// Fetches a single resource by id.
  Future<ResourceModel?> getResourceById(String resourceId) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      return await _resourceRepository.getResourceById(resourceId);
    } catch (_) {
      _errorMessage = 'Failed to load resource details. Please try again.';
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Adds a new resource and refreshes current page on success.
  Future<bool> addResource({
    required String name,
    required String resourceTypeId,
    ResourceStatus? status,
    Map<String, dynamic>? customFieldValues,
    String? location,
    String? imagePath,
    List<Map<String, dynamic>>? blockedPeriods,
    Map<String, dynamic>? weeklySchedule,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      _operationCompleted = false;
      notifyListeners();

      final created = await _resourceRepository.addResource(
        name: name,
        resourceTypeId: resourceTypeId,
        status: status,
        customFieldValues: customFieldValues,
        location: location,
        imagePath: imagePath,
        blockedPeriods: blockedPeriods,
        weeklySchedule: weeklySchedule,
      );

      if (!created) {
        _errorMessage = 'Failed to add resource. Please try again.';
        return false;
      }

      _operationCompleted = true;
      invalidateCache();
      await fetchResources(page: _currentPage, forceRefresh: true);
      return true;
    } catch (_) {
      _errorMessage = 'Failed to add resource. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Updates an existing resource and refreshes current page on success.
  Future<bool> updateResource({
    required String resourceId,
    String? name,
    String? resourceTypeId,
    ResourceStatus? status,
    Map<String, dynamic>? customFieldValues,
    String? location,
    String? imagePath,
    List<Map<String, dynamic>>? blockedPeriods,
    Map<String, dynamic>? weeklySchedule,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      _operationCompleted = false;
      notifyListeners();

      final updated = await _resourceRepository.updateResource(
        resourceId: resourceId,
        name: name,
        resourceTypeId: resourceTypeId,
        status: status,
        customFieldValues: customFieldValues,
        location: location,
        imagePath: imagePath,
        blockedPeriods: blockedPeriods,
        weeklySchedule: weeklySchedule,
      );

      if (!updated) {
        _errorMessage = 'Failed to update resource. Please try again.';
        return false;
      }

      _operationCompleted = true;
      invalidateCache();
      await fetchResources(page: _currentPage, forceRefresh: true);
      return true;
    } catch (_) {
      _errorMessage = 'Failed to update resource. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Deletes a resource and refreshes current page on success.
  Future<DeleteResourceResult> deleteResource(String resourceId) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      _operationCompleted = false;
      notifyListeners();

      final result = await _resourceRepository.deleteResource(resourceId);
      if (!result.success) {
        if (!result.blockedByReservations) {
          _errorMessage = result.message;
        }
        return result;
      }

      _operationCompleted = true;
      invalidateCache();
      await fetchResources(page: _currentPage, forceRefresh: true);
      return result;
    } catch (_) {
      const fallback = DeleteResourceResult.failure(
        message: 'Failed to delete resource. Please try again.',
      );
      _errorMessage = fallback.message;
      return fallback;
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

  /// Resets the operation completed flag.
  void consumeOperationCompleted() {
    _operationCompleted = false;
    notifyListeners();
  }

  String _composeCacheKey({
    required String search,
    ResourceStatus? status,
    String? resourceTypeId,
    String? sort,
  }) {
    final statusPart = status?.apiValue ?? '';
    final resourceTypePart = resourceTypeId?.trim() ?? '';
    final sortPart = sort?.trim() ?? '';
    return '$search|$statusPart|$resourceTypePart|$sortPart';
  }

  @override
  void dispose() {
    _profileSubscription.cancel();
    super.dispose();
  }
}

class _CachedResourcePage {
  const _CachedResourcePage({required this.items, required this.totalPages});

  final List<ResourceModel> items;
  final int totalPages;
}
