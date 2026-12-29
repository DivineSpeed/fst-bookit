import 'dart:convert';
import 'dart:developer';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../config/app_config.dart';
import '../models/paginated_response.dart';
import '../models/resource/resource_operation_result.dart';
import '../models/resource/resource_model.dart';
import 'auth_service.dart';
import 'external_api_response_mixin.dart';

/// Service for resource API operations.
class ResourceService with ExternalApiResponseMixin {
  /// Auth service used to provide bearer headers for API requests.
  final AuthService _authService;

  /// Creates a [ResourceService] with required auth dependency.
  ResourceService({required AuthService authService})
    : _authService = authService;

  /// GET /api/resources
  ///
  /// Supports pagination and optional filters/sorting.
  Future<PaginatedResponse<ResourceModel>> getResources({
    int page = 1,
    int limit = 20,
    String? status,
    String? resourceType,
    String? sort,
    String? search,
  }) async {
    final headers = await _authService.authHeaders();
    final queryParameters = <String, String>{
      'page': '$page',
      'limit': '$limit',
    };

    if (status != null && status.trim().isNotEmpty) {
      queryParameters['status'] = status.trim();
    }
    if (resourceType != null && resourceType.trim().isNotEmpty) {
      queryParameters['resourceType'] = resourceType.trim();
    }
    if (sort != null && sort.trim().isNotEmpty) {
      queryParameters['sort'] = sort.trim();
    }
    if (search != null && search.trim().isNotEmpty) {
      queryParameters['search'] = search.trim();
    }

    final uri = AppConfig.apiUri(
      AppConfig.resourcesEndpoint,
    ).replace(queryParameters: queryParameters);

    log('=== getResources request ===');
    log('URL: $uri');
    log('Method: GET');
    log('Query: $queryParameters');

    final response = await http.get(uri, headers: headers);
    log('=== getResources response ===');
    log('Status: ${response.statusCode}');
    log('Body: ${response.body}');

    final payload = decodeJsonObject(response.body);
    ensureSuccessfulPayload(payload, operation: 'getResources');

    return PaginatedResponse<ResourceModel>.fromJson(
      payload,
      (json) => _resourceFromJsonSafe(json),
    );
  }

  /// GET /api/resources/:id
  Future<ResourceModel> getResourceById(String resourceId) async {
    final headers = await _authService.authHeaders();
    final response = await http.get(
      AppConfig.apiUri('${AppConfig.resourcesEndpoint}/$resourceId'),
      headers: headers,
    );

    final payload = decodeJsonObject(response.body);
    ensureSuccessfulPayload(payload, operation: 'getResourceById');

    final data = payload['data'];
    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        'Invalid API response: expected "data" object for single resource.',
      );
    }

    return ResourceModel.fromJson(data);
  }

  /// POST /api/resources (multipart/form-data)
  ///
  /// [customFieldValues], [blockedPeriods], and [weeklySchedule] are encoded
  /// as JSON strings as required by the backend contract.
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
    final request = await _buildMultipartRequest(
      method: 'POST',
      endpoint: AppConfig.resourcesEndpoint,
      name: name,
      resourceTypeId: resourceTypeId,
      status: status,
      customFieldValues: customFieldValues,
      location: location,
      imagePath: imagePath,
      blockedPeriods: blockedPeriods,
      weeklySchedule: weeklySchedule,
    );

    final payload = await _sendMultipartRequest(
      request,
      operation: 'addResource',
    );
    return readSuccessFlag(payload);
  }

  /// PUT /api/resources/:id (multipart/form-data)
  ///
  /// Only provided fields are sent.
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
    final request = await _buildMultipartRequest(
      method: 'PUT',
      endpoint: '${AppConfig.resourcesEndpoint}/$resourceId',
      name: name,
      resourceTypeId: resourceTypeId,
      status: status,
      customFieldValues: customFieldValues,
      location: location,
      imagePath: imagePath,
      blockedPeriods: blockedPeriods,
      weeklySchedule: weeklySchedule,
    );

    final payload = await _sendMultipartRequest(
      request,
      operation: 'updateResource',
    );
    return readSuccessFlag(payload);
  }

  /// DELETE /api/resources/:id
  Future<DeleteResourceResult> deleteResource(String resourceId) async {
    final headers = await _authService.authHeaders();
    final response = await http.delete(
      AppConfig.apiUri('${AppConfig.resourcesEndpoint}/$resourceId'),
      headers: headers,
    );

    final payload = decodeJsonObject(response.body);

    if (response.statusCode == 409) {
      return DeleteResourceResult.blockedByReservations(
        message: extractApiMessage(
          payload,
          fallback:
              'Cannot delete this resource because it has related reservations.',
        ),
      );
    }

    final success = readSuccessFlag(payload);
    final message = extractApiMessage(
      payload,
      fallback: 'Failed to delete resource.',
    );

    if (!success) {
      return DeleteResourceResult.failure(message: message);
    }

    return DeleteResourceResult.success(message: message);
  }

  Future<http.MultipartRequest> _buildMultipartRequest({
    required String method,
    required String endpoint,
    String? name,
    String? resourceTypeId,
    ResourceStatus? status,
    Map<String, dynamic>? customFieldValues,
    String? location,
    String? imagePath,
    List<Map<String, dynamic>>? blockedPeriods,
    Map<String, dynamic>? weeklySchedule,
  }) async {
    final token = await _authService.getCurrentUserToken();
    final request = http.MultipartRequest(method, AppConfig.apiUri(endpoint))
      ..headers['Authorization'] = 'Bearer $token';

    if (name != null && name.trim().isNotEmpty) {
      request.fields['name'] = name.trim();
    }
    if (resourceTypeId != null && resourceTypeId.trim().isNotEmpty) {
      request.fields['resourceType'] = resourceTypeId.trim();
    }
    if (status != null) {
      request.fields['status'] = _resourceStatusToApiValue(status);
    }
    if (customFieldValues != null) {
      request.fields['customFieldValues'] = jsonEncode(customFieldValues);
    }
    if (location != null && location.trim().isNotEmpty) {
      request.fields['location'] = location.trim();
    }
    if (blockedPeriods == null || blockedPeriods.isEmpty) {
      request.fields['blockedPeriods'] = '[]';
    } else {
      for (var i = 0; i < blockedPeriods.length; i++) {
        final period = blockedPeriods[i];
        final startDate = period['startDate'] ?? period['start'];
        final endDate = period['endDate'] ?? period['end'];

        if (startDate != null) {
          request.fields['blockedPeriods[$i][startDate]'] = startDate
              .toString();
        }
        if (endDate != null) {
          request.fields['blockedPeriods[$i][endDate]'] = endDate.toString();
        }
      }
    }
    if (weeklySchedule != null) {
      request.fields['weeklySchedule'] = jsonEncode(weeklySchedule);
    }
    if (imagePath != null && imagePath.trim().isNotEmpty) {
      final normalizedPath = imagePath.trim();
      final filename = _extractFilename(normalizedPath);
      final mediaType = _inferImageMediaType(normalizedPath);

      request.files.add(
        await http.MultipartFile.fromPath(
          'image',
          normalizedPath,
          filename: filename,
          contentType: mediaType,
        ),
      );
    }

    return request;
  }

  Future<Map<String, dynamic>> _sendMultipartRequest(
    http.MultipartRequest request, {
    required String operation,
  }) async {
    log('=== $operation request ===');
    log('URL: ${request.url}');
    log('Method: ${request.method}');
    log('Fields: ${request.fields}');
    log(
      'Files: ${request.files.map((f) => '${f.field}: ${f.filename}').toList()}',
    );

    final streamedResponse = await request.send();
    final responseString = await streamedResponse.stream.bytesToString();

    log('=== $operation response ===');
    log('Status: ${streamedResponse.statusCode}');
    log('Body: $responseString');

    final payload = decodeJsonObject(responseString);

    if (!readSuccessFlag(payload)) {
      final message = extractOptionalApiMessage(payload);
      if (message == null) {
        throw const FormatException(
          'Invalid API response: "message" is required when "success" is false.',
        );
      }
      throw StateError('$operation failed: $message');
    }

    return payload;
  }

  String _resourceStatusToApiValue(ResourceStatus status) {
    switch (status) {
      case ResourceStatus.available:
        return 'available';
      case ResourceStatus.inUse:
        return 'in_use';
      case ResourceStatus.maintenance:
        return 'maintenance';
      case ResourceStatus.retired:
        return 'retired';
    }
  }

  String _extractFilename(String path) {
    final normalized = path.replaceAll('\\', '/');
    final lastSlash = normalized.lastIndexOf('/');
    if (lastSlash < 0 || lastSlash == normalized.length - 1) {
      return 'resource-image.jpg';
    }

    final filename = normalized.substring(lastSlash + 1).trim();
    return filename.isEmpty ? 'resource-image.jpg' : filename;
  }

  MediaType _inferImageMediaType(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) {
      return MediaType('image', 'png');
    }
    if (lower.endsWith('.webp')) {
      return MediaType('image', 'webp');
    }
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
      return MediaType('image', 'jpeg');
    }

    // Default to jpeg because add-resource currently picks gallery images and
    // backend commonly expects jpeg for generic image uploads.
    return MediaType('image', 'jpeg');
  }

  ResourceModel _resourceFromJsonSafe(Object? json) {
    final map = Map<String, dynamic>.from(json as Map);
    final resourceTypeRaw = map['resourceType'];

    if (resourceTypeRaw is Map) {
      final normalizedType = Map<String, dynamic>.from(resourceTypeRaw);
      normalizedType.putIfAbsent('description', () => '');
      normalizedType.putIfAbsent('customFields', () => <dynamic>[]);

      final iconRaw = normalizedType['icon'];
      if (iconRaw is Map) {
        final normalizedIcon = Map<String, dynamic>.from(iconRaw);
        normalizedIcon.putIfAbsent('codePoint', () => 0);
        normalizedIcon.putIfAbsent('fontFamily', () => 'MaterialIcons');
        normalizedType['icon'] = normalizedIcon;
      }

      map['resourceType'] = normalizedType;
    }

    return ResourceModel.fromJson(map.cast<String, Object?>());
  }
}
