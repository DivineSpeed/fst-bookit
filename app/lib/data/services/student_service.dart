import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../config/app_config.dart';
import '../models/paginated_response.dart';
import '../models/student/student_model.dart';
import 'auth_service.dart';
import 'external_api_response_mixin.dart';

/// Service for student API operations.
class StudentService with ExternalApiResponseMixin {
  /// Auth service used to provide bearer headers for API requests.
  final AuthService _authService;

  /// Creates a [StudentService] with required auth dependency.
  StudentService({required AuthService authService})
    : _authService = authService;

  /// POST /api/students/upload (multipart/form-data)
  Future<StudentUploadResult> uploadStudentsCsv({
    required String filePath,
  }) async {
    debugPrint('[students] CSV upload start: $filePath');
    final token = await _authService.getCurrentUserToken();
    final request = http.MultipartRequest(
      'POST',
      AppConfig.apiUri('${AppConfig.studentsEndpoint}/upload'),
    )..headers['Authorization'] = 'Bearer $token';

    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        filePath,
        contentType: MediaType('text', 'csv'),
      ),
    );

    final streamed = await request.send();
    debugPrint('[students] CSV upload response: ${streamed.statusCode}');
    final body = await streamed.stream.bytesToString();
    debugPrint('[students] CSV upload raw body: $body');
    final payload = decodeJsonObject(body);

    final success = payload['success'] == true;
    final summaryMap = payload['summary'];
    final errorsRaw = payload['errors'];

    final summary = summaryMap is Map<String, dynamic>
        ? StudentUploadSummary.fromJson(summaryMap)
        : const StudentUploadSummary(
            total: 0,
            inserted: 0,
            updated: 0,
            failed: 0,
          );

    final errors = errorsRaw is List
        ? errorsRaw
              .whereType<Map<String, dynamic>>()
              .map(StudentUploadError.fromJson)
              .toList()
        : const <StudentUploadError>[];

    final result = StudentUploadResult(
      success: success,
      summary: summary,
      errors: errors,
      message: extractApiMessage(
        payload,
        fallback: success
            ? 'Students uploaded successfully.'
            : 'Failed to upload students.',
      ),
    );
    debugPrint(
      '[students] CSV upload result: success=${result.success}, '
      'total=${result.summary.total}, inserted=${result.summary.inserted}, '
      'updated=${result.summary.updated}, failed=${result.summary.failed}',
    );
    return result;
  }

  /// GET /api/students
  Future<PaginatedResponse<Student>> getStudents({
    int page = 1,
    int limit = 20,
    String? section,
    String? club,
    String? search,
    String? sort,
  }) async {
    final headers = await _authService.authHeaders();
    final queryParameters = <String, String>{
      'page': '$page',
      'limit': '$limit',
    };

    if (section != null && section.trim().isNotEmpty) {
      queryParameters['section'] = section.trim();
    }
    if (club != null && club.trim().isNotEmpty) {
      queryParameters['club'] = club.trim();
    }
    if (search != null && search.trim().isNotEmpty) {
      queryParameters['search'] = search.trim();
    }
    if (sort != null && sort.trim().isNotEmpty) {
      queryParameters['sort'] = sort.trim();
    }

    final uri = AppConfig.apiUri(
      AppConfig.studentsEndpoint,
    ).replace(queryParameters: queryParameters);

    final response = await http.get(uri, headers: headers);
    final payload = decodeJsonObject(response.body);
    ensureSuccessfulPayload(payload, operation: 'getStudents');

    return PaginatedResponse<Student>.fromJson(
      payload,
      (json) => Student.fromJson(json as Map<String, dynamic>),
    );
  }

  /// GET /api/students/:id
  Future<Student> getStudentById(String studentId) async {
    final headers = await _authService.authHeaders();
    final response = await http.get(
      AppConfig.apiUri('${AppConfig.studentsEndpoint}/$studentId'),
      headers: headers,
    );

    final payload = decodeJsonObject(response.body);
    ensureSuccessfulPayload(payload, operation: 'getStudentById');

    final data = payload['data'];
    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        'Invalid API response: expected "data" object for single student.',
      );
    }

    return Student.fromJson(data);
  }

  /// DELETE /api/students/:id
  Future<bool> deleteStudent(String studentId) async {
    final headers = await _authService.authHeaders();
    final response = await http.delete(
      AppConfig.apiUri('${AppConfig.studentsEndpoint}/$studentId'),
      headers: headers,
    );

    final payload = decodeJsonObject(response.body);
    ensureSuccessfulPayload(payload, operation: 'deleteStudent');
    return true;
  }

  /// DELETE /api/students/section/:section
  Future<bool> deleteStudentsBySection(String section) async {
    final headers = await _authService.authHeaders();
    final encodedSection = Uri.encodeComponent(section);
    final response = await http.delete(
      AppConfig.apiUri('${AppConfig.studentsEndpoint}/section/$encodedSection'),
      headers: headers,
    );

    final payload = decodeJsonObject(response.body);
    ensureSuccessfulPayload(payload, operation: 'deleteStudentsBySection');
    return true;
  }

  /// DELETE /api/students?confirm=true
  Future<bool> deleteAllStudents({required bool confirm}) async {
    if (!confirm) {
      throw ArgumentError.value(
        confirm,
        'confirm',
        'Must be true to delete all students.',
      );
    }

    final headers = await _authService.authHeaders();
    final uri = AppConfig.apiUri(
      AppConfig.studentsEndpoint,
    ).replace(queryParameters: const {'confirm': 'true'});

    final response = await http.delete(uri, headers: headers);
    final payload = decodeJsonObject(response.body);
    ensureSuccessfulPayload(payload, operation: 'deleteAllStudents');
    return true;
  }

  /// GET /api/students/sections
  Future<List<String>> getSections() async {
    final headers = await _authService.authHeaders();
    final response = await http.get(
      AppConfig.apiUri('${AppConfig.studentsEndpoint}/sections'),
      headers: headers,
    );

    final payload = decodeJsonObject(response.body);
    ensureSuccessfulPayload(payload, operation: 'getStudentSections');

    final data = payload['data'] ?? payload['sections'] ?? payload['items'];
    if (data is List) {
      return data.map((item) => item.toString()).toList();
    }

    return const [];
  }

  /// GET /api/students/clubs
  Future<List<String>> getClubs() async {
    final headers = await _authService.authHeaders();
    final uri = AppConfig.apiUri('${AppConfig.studentsEndpoint}/clubs');
    debugPrint('[students] getClubs request: $uri');
    final response = await http.get(uri, headers: headers);
    debugPrint(
      '[students] getClubs response: ${response.statusCode} ${response.body}',
    );

    final payload = decodeJsonObject(response.body);
    ensureSuccessfulPayload(payload, operation: 'getStudentClubs');

    final data = payload['data'] ?? payload['clubs'] ?? payload['items'];
    if (data is List) {
      return data.map((item) => item.toString()).toList();
    }

    return const [];
  }
}
