/// Result model for delete resource type API operations.
class DeleteResourceTypeResult {
  /// Internal constructor shared by all result variants.
  const DeleteResourceTypeResult._({
    required this.success,
    required this.requiresForce,
    required this.message,
    this.deletedCounts,
  });

  /// Whether the delete operation completed successfully.
  final bool success;

  /// Whether the backend requires a force delete due to linked resources.
  final bool requiresForce;

  /// API message describing the operation outcome.
  final String message;

  /// Optional cascade delete counters returned by backend on force delete.
  final Map<String, int>? deletedCounts;

  /// Successful delete result.
  const DeleteResourceTypeResult.success({
    required String message,
    Map<String, int>? deletedCounts,
  }) : this._(
         success: true,
         requiresForce: false,
         message: message,
         deletedCounts: deletedCounts,
       );

  /// Delete blocked result where force deletion can be offered.
  const DeleteResourceTypeResult.requiresForce({required String message})
    : this._(
        success: false,
        requiresForce: true,
        message: message,
      );

  /// Generic failed delete result.
  const DeleteResourceTypeResult.failure({required String message})
    : this._(
        success: false,
        requiresForce: false,
        message: message,
      );
}

/// Result model for update resource type API operations.
class UpdateResourceTypeResult {
  /// Internal constructor shared by all result variants.
  const UpdateResourceTypeResult._({
    required this.success,
    required this.blockedByResources,
    required this.message,
  });

  /// Whether the update operation completed successfully.
  final bool success;

  /// Whether update is blocked because resources currently use this type.
  final bool blockedByResources;

  /// API message describing the operation outcome.
  final String message;

  /// Successful update result.
  const UpdateResourceTypeResult.success({required String message})
    : this._(success: true, blockedByResources: false, message: message);

  /// Conflict result where update is blocked by referenced resources.
  const UpdateResourceTypeResult.blocked({required String message})
    : this._(success: false, blockedByResources: true, message: message);

  /// Generic failed update result.
  const UpdateResourceTypeResult.failure({required String message})
    : this._(success: false, blockedByResources: false, message: message);
}
