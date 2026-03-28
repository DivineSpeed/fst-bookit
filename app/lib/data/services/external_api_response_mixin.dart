import 'dart:convert';

/// Shared helpers for decoding and validating external API responses.
mixin ExternalApiResponseMixin {
  /// Decodes a JSON response body and ensures the root is an object.
  Map<String, dynamic> decodeJsonObject(String source) {
    final decoded = jsonDecode(source);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw const FormatException('Expected a JSON object response from server.');
  }

  /// Extracts the API message field when present.
  ///
  /// Returns null when message is missing or empty.
  String? extractOptionalApiMessage(Map<String, dynamic> payload) {
    final message = payload['message'];
    if (message is String && message.trim().isNotEmpty) {
      return message;
    }
    return null;
  }

  /// Extracts the API message field, or returns a fallback message.
  String extractApiMessage(
    Map<String, dynamic> payload, {
    String fallback = 'Request failed',
  }) {
    return extractOptionalApiMessage(payload) ?? fallback;
  }

  /// Reads the API success flag.
  ///
  /// Throws [FormatException] when the field is missing or not a bool.
  bool readSuccessFlag(Map<String, dynamic> payload) {
    final success = payload['success'];
    if (success is bool) {
      return success;
    }
    throw const FormatException(
      'Invalid API response: missing or non-boolean "success" field.',
    );
  }

  /// Throws when payload indicates failure using the success/message contract.
  void ensureSuccessfulPayload(
    Map<String, dynamic> payload, {
    required String operation,
  }) {
    final success = readSuccessFlag(payload);
    if (!success) {
      final message = extractOptionalApiMessage(payload);
      if (message == null) {
        throw const FormatException(
          'Invalid API response: "message" is required when "success" is false.',
        );
      }
      throw StateError('$operation failed: $message');
    }
  }
}
