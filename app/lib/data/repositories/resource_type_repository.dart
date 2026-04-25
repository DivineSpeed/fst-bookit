import '../models/paginated_response.dart';
import '../models/type/resource_type_operation_result.dart';
import '../models/type/resource_type_model.dart';
import '../services/resource_type_service.dart';

/// Repository for resource type operations.
class ResourceTypeRepository {
  /// Backing API service for remote resource type operations.
  final ResourceTypeService _service;

  /// Creates a repository with a required [ResourceTypeService].
  ResourceTypeRepository({required ResourceTypeService service})
    : _service = service;

  /// Creates a new resource type on the backend.
  Future<bool> addResourceType(ResourceTypeModel resourceType) async {
    return await _service.addResourceType(resourceType: resourceType);
  }

  /// Updates an existing resource type on the backend.
  Future<UpdateResourceTypeResult> updateResourceType({
    required String resourceTypeId,
    required ResourceTypeModel resourceType,
  }) async {
    return await _service.updateResourceType(
      resourceTypeId: resourceTypeId,
      resourceType: resourceType,
    );
  }

  /// Fetches a paginated list of resource types.
  ///
  /// Pass [search] to filter by name using case-insensitive partial matching.
  Future<PaginatedResponse<ResourceTypeModel>> getResourceTypes({
    int page = 1,
    int limit = 10,
    String? search,
  }) async {
    return await _service.getResourceTypes(
      page: page,
      limit: limit,
      search: search,
    );
  }

  /// Deletes a resource type by id. If [force] is true, cascade deletes linked data.
  Future<DeleteResourceTypeResult> deleteResourceType({
    required String resourceTypeId,
    bool force = false,
  }) async {
    return await _service.deleteResourceType(
      resourceTypeId: resourceTypeId,
      force: force,
    );
  }
}
