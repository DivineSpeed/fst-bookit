import '../models/reservation/reservation_model.dart';
import '../services/reservation_service.dart';

class ReservationRepository {
  final ReservationService _reservationService;

  ReservationRepository({required ReservationService reservationService})
      : _reservationService = reservationService;

  Future<ReservationModel> createReservation({
    required String token,
    required String resourceId,
    required DateTime startTime,
    required DateTime endTime,
    String? purpose,
    String? section,
    String? club,
    bool isRecurring = false,
  }) => _reservationService.createReservation(
        token: token,
        resourceId: resourceId,
        startTime: startTime,
        endTime: endTime,
        purpose: purpose,
        section: section,
        club: club,
        isRecurring: isRecurring,
      );

  Future<ReservationsPage> getMyReservations({
    required String token,
    String? status,
    String? search,
    int page = 1,
    int limit = 20,
  }) => _reservationService.getMyReservations(
        token: token,
        status: status,
        search: search,
        page: page,
        limit: limit,
      );

  Future<ReservationsPage> getAllReservations({
    required String token,
    String? status,
    String? search,
    int page = 1,
    int limit = 20,
  }) => _reservationService.getAllReservations(
        token: token,
        status: status,
        search: search,
        page: page,
        limit: limit,
      );

  Future<ReservationModel> getReservationById({
    required String token,
    required String id,
  }) => _reservationService.getReservationById(token: token, id: id);

  Future<ReservationModel> cancelReservation({
    required String token,
    required String id,
  }) => _reservationService.cancelReservation(token: token, id: id);

  Future<ReservationModel> approveReservation({
    required String token,
    required String id,
    String? adminNote,
  }) => _reservationService.approveReservation(
        token: token,
        id: id,
        adminNote: adminNote,
      );

  Future<ReservationModel> rejectReservation({
    required String token,
    required String id,
    required String adminNote,
  }) => _reservationService.rejectReservation(
        token: token,
        id: id,
        adminNote: adminNote,
      );
}