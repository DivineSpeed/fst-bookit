import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../../config/app_config.dart';
import '../models/issue/issue_model.dart';

/// Service for issue report API operations.
class IssueService {
  final String _baseUrl = AppConfig.apiBaseUrl;

  Map<String, String> _headers(String token) => {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      };

  // ── Create (multipart/form-data) ──────────────────────────────────────────

  /// POST /api/issues
  ///
  /// Submits a new issue report with optional photo attachments.
  Future<IssueModel> createIssue({
    required String token,
    required String resourceId,
    required IssueType type,
    required String description,
    List<String> imagePaths = const [],
  }) async {
    final uri = Uri.parse('$_baseUrl/issues');

    final request = http.MultipartRequest('POST', uri)
      ..headers['Authorization'] = 'Bearer $token'
      ..fields['resource'] = resourceId
      ..fields['type'] = type.apiValue
      ..fields['description'] = description;

    for (final path in imagePaths) {
      final file = File(path);
      if (!await file.exists()) continue;
      final filename = path.split('/').last;
      final mediaType = _inferMediaType(path);
      request.files.add(
        await http.MultipartFile.fromPath(
          'images',
          path,
          filename: filename,
          contentType: mediaType,
        ),
      );
    }

    log('=== createIssue request ===');
    log('URL: $uri');
    log('Fields: ${request.fields}');
    log('Files: ${request.files.map((f) => f.filename).toList()}');

    final streamed = await request.send();
    final body = await streamed.stream.bytesToString();

    log('=== createIssue response ===');
    log('Status: ${streamed.statusCode}');
    log('Body: $body');

    final rb = jsonDecode(body) as Map<String, dynamic>;

    if ((streamed.statusCode != 200 && streamed.statusCode != 201) ||
        rb['success'] != true) {
      throw Exception(rb['message'] ?? 'Failed to create issue report');
    }

    return IssueModel.fromJson(rb['data'] as Map<String, Object?>);
  }

  // ── My issues (teacher/club) ──────────────────────────────────────────────

  /// GET /api/issues/my
  Future<IssuesPage> getMyIssues({
    required String token,
    IssueStatus? status,
    IssueType? type,
    String? search,
    int page = 1,
    int limit = 20,
  }) async {
    final params = <String, String>{
      'sort': '-createdAt',
      'page': '$page',
      'limit': '$limit',
    };
    if (status != null) params['status'] = status.apiValue;
    if (type != null) params['type'] = type.apiValue;

    final uri =
        Uri.parse('$_baseUrl/issues/my').replace(queryParameters: params);

    final response = await http.get(uri, headers: _headers(token));

    log('>>> [getMyIssues] status: ${response.statusCode}');
    log('>>> [getMyIssues] body: ${response.body.substring(0, response.body.length.clamp(0, 500))}');

    final body = jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode != 200 || body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to load issue reports');
    }

    List<IssueModel> data = (body['data'] as List)
        .map((e) => IssueModel.fromJson(e as Map<String, Object?>))
        .toList();

    if (search != null && search.isNotEmpty) {
      final q = search.toLowerCase();
      data = data
          .where(
            (i) =>
                (i.resource?.name.toLowerCase().contains(q) ?? false) ||
                i.description.toLowerCase().contains(q),
          )
          .toList();
    }

    final pagination = body['pagination'] as Map<String, dynamic>;
    return IssuesPage(
      issues: data,
      currentPage: pagination['page'] as int,
      totalPages: pagination['totalPages'] as int,
      totalDocs: pagination['totalDocs'] as int,
    );
  }

  // ── All issues (admin) ────────────────────────────────────────────────────

  /// GET /api/issues
  Future<IssuesPage> getAllIssues({
    required String token,
    IssueStatus? status,
    IssueType? type,
    String? resourceId,
    String? search,
    int page = 1,
    int limit = 20,
  }) async {
    final params = <String, String>{
      'sort': '-createdAt',
      'page': '$page',
      'limit': '$limit',
    };
    if (status != null) params['status'] = status.apiValue;
    if (type != null) params['type'] = type.apiValue;
    if (resourceId != null) params['resource'] = resourceId;

    final uri =
        Uri.parse('$_baseUrl/issues').replace(queryParameters: params);

    final response = await http.get(uri, headers: _headers(token));
    final body = jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode != 200 || body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to load issue reports');
    }

    List<IssueModel> data = (body['data'] as List)
        .map((e) => IssueModel.fromJson(e as Map<String, Object?>))
        .toList();

    if (search != null && search.isNotEmpty) {
      final q = search.toLowerCase();
      data = data
          .where(
            (i) =>
                (i.resource?.name.toLowerCase().contains(q) ?? false) ||
                (i.reportedBy?.name.toLowerCase().contains(q) ?? false) ||
                i.description.toLowerCase().contains(q),
          )
          .toList();
    }

    final pagination = body['pagination'] as Map<String, dynamic>;
    return IssuesPage(
      issues: data,
      currentPage: pagination['page'] as int,
      totalPages: pagination['totalPages'] as int,
      totalDocs: pagination['totalDocs'] as int,
    );
  }

  // ── Single issue ──────────────────────────────────────────────────────────

  /// GET /api/issues/:id
  Future<IssueModel> getIssueById({
    required String token,
    required String id,
  }) async {
    final uri = Uri.parse('$_baseUrl/issues/$id');
    final response = await http.get(uri, headers: _headers(token));
    final body = jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode != 200 || body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to load issue report');
    }
    return IssueModel.fromJson(body['data'] as Map<String, Object?>);
  }

  // ── Update status (admin) ─────────────────────────────────────────────────

  /// PATCH /api/issues/:id/status
  Future<IssueModel> updateIssueStatus({
    required String token,
    required String id,
    required IssueStatus status,
  }) async {
    final uri = Uri.parse('$_baseUrl/issues/$id/status');
    final rb = jsonEncode({'status': status.apiValue});

    final response = await http.patch(uri, headers: _headers(token), body: rb);
    final body = jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode != 200 || body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to update issue status');
    }
    return IssueModel.fromJson(body['data'] as Map<String, Object?>);
  }

  // ── Delete (admin) ────────────────────────────────────────────────────────

  /// DELETE /api/issues/:id
  Future<void> deleteIssue({
    required String token,
    required String id,
  }) async {
    final uri = Uri.parse('$_baseUrl/issues/$id');
    final response = await http.delete(uri, headers: _headers(token));
    final body = jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode != 200 || body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to delete issue report');
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  MediaType _inferMediaType(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return MediaType('image', 'png');
    if (lower.endsWith('.webp')) return MediaType('image', 'webp');
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
      return MediaType('image', 'jpeg');
    }
    return MediaType('image', 'jpeg');
  }
}