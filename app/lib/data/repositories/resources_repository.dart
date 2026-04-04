import '../models/resource/resource_model.dart';
import '../models/resource_type/resource_type_model.dart';
import '../services/resources_service.dart';

class ResourcesRepository {
  final ResourcesService _resourcesService;

  ResourcesRepository({required ResourcesService resourcesService})
      : _resourcesService = resourcesService;

  Future<List<ResourceTypeModel>> getResourceTypes({
    required String token,
  }) {
    return _resourcesService.getResourceTypes(token: token);
  }

  Future<ResourceModel> getResourceById({
    required String token,
    required String id,
  }) {
    return _resourcesService.getResourceById(token: token, id: id);
  }

  Future<ResourcesPage> getResources({
    required String token,
    String? resourceTypeId,
    String? status,
    String? search,
    int? minCapacity,
    int? maxCapacity,
    int page = 1,
    int limit = 20,
  }) {
    return _resourcesService.getResources(
      token: token,
      resourceTypeId: resourceTypeId,
      status: status,
      search: search,
      minCapacity: minCapacity,
      maxCapacity: maxCapacity,
      page: page,
      limit: limit,
    );
  }
}