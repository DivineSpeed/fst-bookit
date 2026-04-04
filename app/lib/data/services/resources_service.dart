import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/resource/resource_model.dart';
import '../models/resource_type/resource_type_model.dart';
import '../../../config/app_config.dart';

class ResourcesService {
  final String _baseUrl = AppConfig.apiBaseUrl;

  Map<String, String> _headers(String token) => {
    'Authorization': 'Bearer $token',
    'Content-Type': 'application/json',
  };

  // ── Resource Types ──────────────────────────────────────────────────────────

  Future<List<ResourceTypeModel>> getResourceTypes({
    required String token,
  }) async {
    final uri = Uri.parse('$_baseUrl/resource-types?sort=name');
    final response = await http.get(uri, headers: _headers(token));
    final body = jsonDecode(response.body);
    if (response.statusCode != 200 || body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to load resource types');
    }
    return (body['data'] as List)
        .map((e) => ResourceTypeModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ── Single Resource ─────────────────────────────────────────────────────────

  Future<ResourceModel> getResourceById({
    required String token,
    required String id,
  }) async {
    final uri = Uri.parse('$_baseUrl/resources/$id');
    final response = await http.get(uri, headers: _headers(token));
    final body = jsonDecode(response.body);
    if (response.statusCode != 200 || body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to load resource');
    }
    return ResourceModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  // ── Resources List ──────────────────────────────────────────────────────────

  Future<ResourcesPage> getResources({
    required String token,
    String? resourceTypeId,
    String? status,
    String? search,
    int? minCapacity,
    int? maxCapacity,
    int page = 1,
    int limit = 20,
  }) async {
    final params = <String, String>{
      'sort': '-createdAt',
      'page': '$page',
      'limit': '$limit',
    };

    if (resourceTypeId != null) params['resourceType'] = resourceTypeId;
    if (status != null) params['status'] = status;
    if (minCapacity != null) {
      params['customFieldValues.capacity[gte]'] = '$minCapacity';
    }
    if (maxCapacity != null) {
      params['customFieldValues.capacity[lte]'] = '$maxCapacity';
    }

    final uri = Uri.parse(
      '$_baseUrl/resources',
    ).replace(queryParameters: params);

    final response = await http.get(uri, headers: _headers(token));
    final body = jsonDecode(response.body);

    if (response.statusCode != 200 || body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to load resources');
    }

    List<ResourceModel> data = (body['data'] as List)
        .map((e) => ResourceModel.fromJson(e as Map<String, dynamic>))
        .toList();

    // Recherche locale par nom — le backend ne supporte pas regex sur name
    if (search != null && search.isNotEmpty) {
      final q = search.toLowerCase();
      data = data.where((r) => r.name.toLowerCase().contains(q)).toList();
    }

    final pagination = body['pagination'] as Map<String, dynamic>;

    return ResourcesPage(
      resources: data,
      currentPage: pagination['page'] as int,
      totalPages: pagination['totalPages'] as int,
      totalDocs: pagination['totalDocs'] as int,
    );
  }
}

class ResourcesPage {
  final List<ResourceModel> resources;
  final int currentPage;
  final int totalPages;
  final int totalDocs;

  const ResourcesPage({
    required this.resources,
    required this.currentPage,
    required this.totalPages,
    required this.totalDocs,
  });

  bool get hasMore => currentPage < totalPages;
}