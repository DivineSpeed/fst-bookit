import '../models/paginated_response.dart';
import '../models/resource/resource_operation_result.dart';
import '../models/resource/resource_model.dart';
import '../services/resource_service.dart';

/// Repository for resource operations.
class ResourceRepository {
  /// Backing API service for remote resource operations.
  final ResourceService _service;

  /// Creates a repository with a required [ResourceService].
  ResourceRepository({required ResourceService service}) : _service = service;

  /// Fetches a paginated list of resources.
  Future<PaginatedResponse<ResourceModel>> getResources({
    int page = 1,
    int limit = 20,
    String? status,
    String? resourceType,
    String? sort,
    String? search,
  }) async {
    return await _service.getResources(
      page: page,
      limit: limit,
      status: status,
      resourceType: resourceType,
      sort: sort,
      search: search,
    );
  }

  /// Fetches one resource by id.
  Future<ResourceModel> getResourceById(String resourceId) async {
    return await _service.getResourceById(resourceId);
  }

  /// Creates a resource using multipart/form-data.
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
    return await _service.addResource(
      name: name,
      resourceTypeId: resourceTypeId,
      status: status,
      customFieldValues: customFieldValues,
      location: location,
      imagePath: imagePath,
      blockedPeriods: blockedPeriods,
      weeklySchedule: weeklySchedule,
    );
  }

  /// Updates a resource using multipart/form-data.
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
    return await _service.updateResource(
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
  }

  /// Deletes a resource by id.
  Future<DeleteResourceResult> deleteResource(String resourceId) async {
    return await _service.deleteResource(resourceId);
  }
}
