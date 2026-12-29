/// Result model for delete resource API operations.
class DeleteResourceResult {
  /// Internal constructor shared by all result variants.
  const DeleteResourceResult._({
    required this.success,
    required this.blockedByReservations,
    required this.message,
  });

  /// Whether the delete operation completed successfully.
  final bool success;

  /// Whether delete is blocked because related reservations still exist.
  final bool blockedByReservations;

  /// API message describing the operation outcome.
  final String message;

  /// Successful delete result.
  const DeleteResourceResult.success({required String message})
    : this._(
        success: true,
        blockedByReservations: false,
        message: message,
      );

  /// Conflict result where delete is blocked by linked reservations.
  const DeleteResourceResult.blockedByReservations({required String message})
    : this._(
        success: false,
        blockedByReservations: true,
        message: message,
      );

  /// Generic failed delete result.
  const DeleteResourceResult.failure({required String message})
    : this._(
        success: false,
        blockedByReservations: false,
        message: message,
      );
}
