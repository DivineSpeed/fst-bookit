import 'package:flutter/material.dart';

import '../../../data/models/paginated_response.dart';
import '../../../data/models/type/resource_type_operation_result.dart';
import '../../../data/models/type/resource_type_model.dart';
import '../../../data/repositories/resource_type_repository.dart';

/// ViewModel for managing resource types with pagination and query-aware caching.
class TypesViewModel extends ChangeNotifier {
  /// Repository providing resource type CRUD operations.
  final ResourceTypeRepository _resourceTypeRepository;

  TypesViewModel({required ResourceTypeRepository resourceTypeRepository})
    : _resourceTypeRepository = resourceTypeRepository;

  /// Default page size for API requests.
  static const int _pageSize = 10;

  /// Cache of fetched pages grouped by normalized search query.
  final Map<String, Map<int, _CachedResourceTypePage>> _pageCache = {};

  /// The currently displayed resource types.
  final List<ResourceTypeModel> _resourceTypes = [];

  /// Current page number in the paginated list.
  int _currentPage = 1;

  /// Total pages available from backend pagination.
  int _totalPages = 1;

  /// Indicates whether a list or mutation request is currently running.
  bool _isLoading = false;

  /// Last user-facing error message emitted by this view model.
  String? _errorMessage;

  /// Completion flag used by UI to react once to successful operations.
  bool _operationCompleted = false;

  /// The active normalized search query used for list fetches.
  String _activeSearchQuery = '';

  /// Expose immutable copies of internal state.
  List<ResourceTypeModel> get resourceTypes =>
      List.unmodifiable(_resourceTypes);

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

  /// Fetches resource types for the given [page].
  ///
  /// Returns cached data if the page was already fetched.
  /// Pass [forceRefresh] to bypass the cache.
  Future<void> fetchResourceTypes({
    int page = 1,
    bool forceRefresh = false,
    String? searchQuery,
  }) async {
    final normalizedSearch = (searchQuery ?? _activeSearchQuery)
        .trim()
        .toLowerCase();
    _activeSearchQuery = normalizedSearch;

    final queryCache = _pageCache[normalizedSearch];

    // Serve from cache if available
    if (!forceRefresh && queryCache != null && queryCache.containsKey(page)) {
      final cachedPage = queryCache[page]!;
      _resourceTypes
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

      final PaginatedResponse<ResourceTypeModel> response =
          await _resourceTypeRepository.getResourceTypes(
            page: page,
            limit: _pageSize,
            search: normalizedSearch.isEmpty ? null : normalizedSearch,
          );

      // Update cache and current list
      final updatedQueryCache = _pageCache.putIfAbsent(
        normalizedSearch,
        () => {},
      );
      updatedQueryCache[page] = _CachedResourceTypePage(
        items: List.unmodifiable(response.data),
        totalPages: response.pagination.totalPages,
      );
      _resourceTypes
        ..clear()
        ..addAll(response.data);
      _currentPage = response.pagination.page;
      _totalPages = response.pagination.totalPages;
    } catch (_) {
      _errorMessage = 'Failed to load resource types. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Loads the next page if available.
  Future<void> nextPage() async {
    if (hasNextPage) await fetchResourceTypes(page: _currentPage + 1);
  }

  /// Loads the previous page if available.
  Future<void> previousPage() async {
    if (hasPreviousPage) await fetchResourceTypes(page: _currentPage - 1);
  }

  /// Clears the page cache, forcing fresh data on next fetch.
  void invalidateCache() {
    _pageCache.clear();
  }

  /// Deletes a resource type and refreshes current page when successful.
  Future<DeleteResourceTypeResult> deleteResourceType({
    required String resourceTypeId,
    bool force = false,
  }) async {
    try {
      _errorMessage = null;
      _operationCompleted = false;
      notifyListeners();

      final result = await _resourceTypeRepository.deleteResourceType(
        resourceTypeId: resourceTypeId,
        force: force,
      );

      if (result.success) {
        _operationCompleted = true;
        invalidateCache();
        await fetchResourceTypes(
          page: _currentPage,
          forceRefresh: true,
        );
        return result;
      }

      if (!result.requiresForce) {
        _errorMessage = result.message;
        notifyListeners();
      }

      return result;
    } catch (_) {
      const fallback = DeleteResourceTypeResult.failure(
        message: 'Failed to delete resource type. Please try again.',
      );
      _errorMessage = fallback.message;
      notifyListeners();
      return fallback;
    }
  }

  /// Updates a resource type and refreshes current page when successful.
  Future<UpdateResourceTypeResult> updateResourceType({
    required String resourceTypeId,
    required ResourceTypeModel resourceType,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      _operationCompleted = false;
      notifyListeners();

      final result = await _resourceTypeRepository.updateResourceType(
        resourceTypeId: resourceTypeId,
        resourceType: resourceType,
      );

      if (result.success) {
        _operationCompleted = true;
        invalidateCache();
        await fetchResourceTypes(
          page: _currentPage,
          forceRefresh: true,
        );
        return result;
      }

      if (!result.blockedByResources) {
        _errorMessage = result.message;
        notifyListeners();
      }

      return result;
    } catch (_) {
      const fallback = UpdateResourceTypeResult.failure(
        message: 'Failed to update resource type. Please try again.',
      );
      _errorMessage = fallback.message;
      notifyListeners();
      return fallback;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Adds a new resource type, invalidates the cache, and refreshes.
  Future<void> addResourceType(ResourceTypeModel resourceType) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      _operationCompleted = false;
      notifyListeners();

      final created = await _resourceTypeRepository.addResourceType(
        resourceType,
      );
      if (!created) {
        _errorMessage = 'Failed to add resource type. Please try again.';
        return;
      }

      _operationCompleted = true;

      // Cache is stale after a mutation — clear it and refetch
      invalidateCache();
      await fetchResourceTypes(page: _currentPage);
    } catch (_) {
      _errorMessage = 'Failed to add resource type. Please try again.';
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
}

class _CachedResourceTypePage {
  /// Stores a cached page result and its pagination metadata.
  const _CachedResourceTypePage({
    required this.items,
    required this.totalPages,
  });

  /// Cached items for a given query + page combination.
  final List<ResourceTypeModel> items;

  /// Total pages for the query at the time this page was cached.
  final int totalPages;
}
