import 'dart:convert';
import 'dart:developer';

import 'package:fst_book_it/data/services/external_api_response_mixin.dart';
import 'package:http/http.dart' as http;

import '../../config/app_config.dart';
import '../models/paginated_response.dart';
import '../models/type/resource_type_operation_result.dart';
import '../models/type/resource_type_model.dart';
import 'auth_service.dart';

/// Service for resource type API operations.
class ResourceTypeService with ExternalApiResponseMixin {
  /// Auth service used to provide bearer headers for API requests.
  final AuthService _authService;

  /// Creates a [ResourceTypeService] with required auth dependency.
  ResourceTypeService({required AuthService authService})
    : _authService = authService;

  /// POST /api/resource-types
  ///
  /// Returns true when backend confirms successful creation.
  Future<bool> addResourceType({
    required ResourceTypeModel resourceType,
  }) async {
    final headers = await _authService.authHeaders();
    final response = await http.post(
      AppConfig.apiUri(AppConfig.resourceTypesEndpoint),
      headers: headers,
      body: jsonEncode(resourceType.toJson()),
    );

    final payload = decodeJsonObject(response.body);
    final success = readSuccessFlag(payload);

    if (!success) {
      final message = extractApiMessage(
        payload,
        fallback: 'Failed to add resource type.',
      );
      log('addResourceType failed: $message');
      return false;
    }

    return true;
  }

  /// PUT /api/resource-types/:id
  ///
  /// Update is blocked with 409 when resources reference this type.
  Future<UpdateResourceTypeResult> updateResourceType({
    required String resourceTypeId,
    required ResourceTypeModel resourceType,
  }) async {
    final headers = await _authService.authHeaders();
    final response = await http.put(
      AppConfig.apiUri('${AppConfig.resourceTypesEndpoint}/$resourceTypeId'),
      headers: headers,
      body: jsonEncode(resourceType.toJson()),
    );

    final payload = decodeJsonObject(response.body);

    if (response.statusCode == 409) {
      return UpdateResourceTypeResult.blocked(
        message: extractApiMessage(
          payload,
          fallback:
              'Cannot edit: this type is currently used by one or more resources.',
        ),
      );
    }

    final success = readSuccessFlag(payload);
    final message = extractApiMessage(
      payload,
      fallback: 'Failed to update resource type.',
    );

    if (!success) {
      return UpdateResourceTypeResult.failure(message: message);
    }

    return UpdateResourceTypeResult.success(message: message);
  }

  /// GET /api/resource-types?page={page}&limit={limit}&search={search}
  ///
  /// Returns a paginated list of [ResourceTypeModel].
  ///
  /// When [search] is provided, backend applies case-insensitive partial
  /// matching on resource type names.
  Future<PaginatedResponse<ResourceTypeModel>> getResourceTypes({
    int page = 1,
    int limit = 10,
    String? search,
  }) async {
    final token = await _authService.getCurrentUserToken();
    log('Current user token: $token');
    final headers = await _authService.authHeaders();
    final queryParameters = <String, String>{
      'page': '$page',
      'limit': '$limit',
    };
    final normalizedSearch = search?.trim();
    if (normalizedSearch != null && normalizedSearch.isNotEmpty) {
      queryParameters['search'] = normalizedSearch;
    }
    final uri = AppConfig.apiUri(
      AppConfig.resourceTypesEndpoint,
    ).replace(queryParameters: queryParameters);

    final response = await http.get(uri, headers: headers);
    final payload = decodeJsonObject(response.body);
    ensureSuccessfulPayload(payload, operation: 'getResourceTypes');

    return PaginatedResponse<ResourceTypeModel>.fromJson(
      payload,
      (json) => ResourceTypeModel.fromJson(json as Map<String, Object?>),
    );
  }

  /// DELETE /api/resource-types/:id
  ///
  /// When [force] is true, sends ?force=true to cascade delete related data.
  Future<DeleteResourceTypeResult> deleteResourceType({
    required String resourceTypeId,
    bool force = false,
  }) async {
    final headers = await _authService.authHeaders();
    final endpoint = force
        ? '${AppConfig.resourceTypesEndpoint}/$resourceTypeId?force=true'
        : '${AppConfig.resourceTypesEndpoint}/$resourceTypeId';
    final response = await http.delete(
      AppConfig.apiUri(endpoint),
      headers: headers,
    );

    final payload = decodeJsonObject(response.body);

    if (response.statusCode == 409) {
      return DeleteResourceTypeResult.requiresForce(
        message: extractApiMessage(
          payload,
          fallback:
              'Cannot delete this type because related resources still exist.',
        ),
      );
    }

    final success = readSuccessFlag(payload);
    final message = extractApiMessage(
      payload,
      fallback: 'Failed to delete resource type.',
    );

    if (!success) {
      return DeleteResourceTypeResult.failure(message: message);
    }

    final deletedCountsRaw = payload['deletedCounts'];
    Map<String, int>? deletedCounts;
    if (deletedCountsRaw is Map<String, dynamic>) {
      deletedCounts = deletedCountsRaw.map(
        (key, value) => MapEntry(key, (value as num).toInt()),
      );
    }

    return DeleteResourceTypeResult.success(
      message: message,
      deletedCounts: deletedCounts,
    );
  }
}
