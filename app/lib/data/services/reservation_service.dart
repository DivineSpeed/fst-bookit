import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/reservation/reservation_model.dart';
import '../../../config/app_config.dart';

class ReservationService {
  final String _baseUrl = AppConfig.apiBaseUrl;

  Map<String, String> _headers(String token) => {
    'Authorization': 'Bearer $token',
    'Content-Type': 'application/json',
  };

  // ── Create ─────────────────────────────────────────────────────────────────

  Future<ReservationModel> createReservation({
    required String token,
    required String resourceId,
    required DateTime startTime,
    required DateTime endTime,
    String? purpose,
    String? section,
    String? club,
    bool isRecurring = false,
  }) async {
    final uri = Uri.parse('$_baseUrl/reservations');
    final body = jsonEncode({
      'resource': resourceId,
      'startTime': startTime.toUtc().toIso8601String(),
      'endTime': endTime.toUtc().toIso8601String(),
      if (purpose != null && purpose.isNotEmpty) 'purpose': purpose,
      if (section != null && section.isNotEmpty) 'section': section,
      if (club != null && club.isNotEmpty) 'club': club,
      'isRecurring': isRecurring,
    });

    final response = await http.post(uri, headers: _headers(token), body: body);
    final rb = jsonDecode(response.body);

    if (response.statusCode != 201 || rb['success'] != true) {
      throw Exception(rb['message'] ?? 'Failed to create reservation');
    }
    return ReservationModel.fromJson(rb['data'] as Map<String, Object?>);
  }

  // ── My reservations (teacher/club) ─────────────────────────────────────────

  Future<ReservationsPage> getMyReservations({
    required String token,
    String? status,
    String? search,
    int page = 1,
    int limit = 20,
  }) async {
    final params = <String, String>{
      'sort': '-createdAt',
      'page': '$page',
      'limit': '$limit',
    };
    if (status != null) params['status'] = status;

    final uri = Uri.parse(
      '$_baseUrl/reservations/my',
    ).replace(queryParameters: params);

    final response = await http.get(uri, headers: _headers(token));

    print('>>> [getMyReservations] status: ${response.statusCode}');
    print(
      '>>> [getMyReservations] body: ${response.body.substring(0, response.body.length.clamp(0, 500))}',
    );

    final body = jsonDecode(response.body);

    if (response.statusCode != 200 || body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to load reservations');
    }

    List<ReservationModel> data = (body['data'] as List)
        .map((e) => ReservationModel.fromJson(e as Map<String, Object?>))
        .toList();

    // recherche locale par nom de ressource
    if (search != null && search.isNotEmpty) {
      final q = search.toLowerCase();
      data = data
          .where((r) => r.resource.name.toLowerCase().contains(q))
          .toList();
    }

    final pagination = body['pagination'] as Map<String, dynamic>;
    return ReservationsPage(
      reservations: data,
      currentPage: pagination['page'] as int,
      totalPages: pagination['totalPages'] as int,
      totalDocs: pagination['totalDocs'] as int,
    );
  }

  // ── All reservations (admin) ───────────────────────────────────────────────

  Future<ReservationsPage> getAllReservations({
    required String token,
    String? status,
    String? search,
    int page = 1,
    int limit = 20,
  }) async {
    final params = <String, String>{
      'sort': '-createdAt',
      'page': '$page',
      'limit': '$limit',
    };
    if (status != null) params['status'] = status;

    final uri = Uri.parse(
      '$_baseUrl/reservations',
    ).replace(queryParameters: params);

    final response = await http.get(uri, headers: _headers(token));
    final body = jsonDecode(response.body);

    if (response.statusCode != 200 || body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to load reservations');
    }

    List<ReservationModel> data = (body['data'] as List)
        .map((e) => ReservationModel.fromJson(e as Map<String, Object?>))
        .toList();

    // recherche locale par nom user ou resource
    if (search != null && search.isNotEmpty) {
      final q = search.toLowerCase();
      data = data
          .where(
            (r) =>
                r.resource.name.toLowerCase().contains(q) ||
                (r.user?.name.toLowerCase().contains(q) ?? false),
          )
          .toList();
    }

    final pagination = body['pagination'] as Map<String, dynamic>;
    return ReservationsPage(
      reservations: data,
      currentPage: pagination['page'] as int,
      totalPages: pagination['totalPages'] as int,
      totalDocs: pagination['totalDocs'] as int,
    );
  }

  // ── Single ─────────────────────────────────────────────────────────────────

  Future<ReservationModel> getReservationById({
    required String token,
    required String id,
  }) async {
    final uri = Uri.parse('$_baseUrl/reservations/$id');
    final response = await http.get(uri, headers: _headers(token));
    final body = jsonDecode(response.body);

    if (response.statusCode != 200 || body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to load reservation');
    }
    return ReservationModel.fromJson(body['data'] as Map<String, Object?>);
  }

  // ── Cancel (teacher/club) ──────────────────────────────────────────────────

  Future<ReservationModel> cancelReservation({
    required String token,
    required String id,
  }) async {
    final uri = Uri.parse('$_baseUrl/reservations/$id/cancel');
    final response = await http.patch(uri, headers: _headers(token));
    final body = jsonDecode(response.body);

    if (response.statusCode != 200 || body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to cancel reservation');
    }

    final data = body['data'];

    if (data is Map<String, Object?> || data is Map<String, dynamic>) {
      try {
        return ReservationModel.fromJson(
          (data as Map).cast<String, Object?>(),
        );
      } catch (_) {
        // If the response shape is not fully compatible, reload the reservation.
        return await getReservationById(token: token, id: id);
      }
    }

    if (data is String) {
      try {
        final parsed = jsonDecode(data);
        if (parsed is Map<String, Object?>) {
          return ReservationModel.fromJson(parsed);
        }
      } catch (_) {
        // ignore, fallback below
      }
    }

    // Some endpoints may return a non-object payload after cancellation.
    // In that case, reload the reservation from the server to recover the updated state.
    return await getReservationById(token: token, id: id);
  }

  // ── Approve (admin) ────────────────────────────────────────────────────────

  Future<ReservationModel> approveReservation({
    required String token,
    required String id,
    String? adminNote,
  }) async {
    final uri = Uri.parse('$_baseUrl/reservations/$id/approve');
    final body = jsonEncode({
      if (adminNote != null && adminNote.isNotEmpty) 'adminNote': adminNote,
    });

    final response = await http.patch(
      uri,
      headers: _headers(token),
      body: body,
    );
    final rb = jsonDecode(response.body);

    if (response.statusCode != 200 || rb['success'] != true) {
      throw Exception(rb['message'] ?? 'Failed to approve reservation');
    }
    return ReservationModel.fromJson(rb['data'] as Map<String, Object?>);
  }

  // ── Reject (admin) ─────────────────────────────────────────────────────────

  Future<ReservationModel> rejectReservation({
    required String token,
    required String id,
    required String adminNote,
  }) async {
    final uri = Uri.parse('$_baseUrl/reservations/$id/reject');
    final body = jsonEncode({'adminNote': adminNote});

    final response = await http.patch(
      uri,
      headers: _headers(token),
      body: body,
    );
    final rb = jsonDecode(response.body);

    if (response.statusCode != 200 || rb['success'] != true) {
      throw Exception(rb['message'] ?? 'Failed to reject reservation');
    }
    return ReservationModel.fromJson(rb['data'] as Map<String, Object?>);
  }
}

// ── Page wrapper ──────────────────────────────────────────────────────────────

class ReservationsPage {
  final List<ReservationModel> reservations;
  final int currentPage;
  final int totalPages;
  final int totalDocs;

  const ReservationsPage({
    required this.reservations,
    required this.currentPage,
    required this.totalPages,
    required this.totalDocs,
  });

  bool get hasMore => currentPage < totalPages;
}
