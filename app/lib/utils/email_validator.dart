import 'package:email_validator/email_validator.dart' as email_validator;

/// Utility class for validating email addresses with customizable messages.
///
/// This validator provides three-level validation:
/// 1. Format validation: Ensures the email follows standard RFC 5322 format
/// 2. Domain validation: Optionally restricts emails to specific allowed domains
/// 3. Required validation: Checks if the email field is empty
class EmailValidatorUtil {
  final String requiredMessage;

  final String invalidMessage;
  final String domainMessage;

  /// List of allowed domains (e.g., ['mit.edu', 'harvard.edu']).
  ///
  /// If `null` or empty, domain validation is skipped and any domain is accepted.
  /// Domain matching is case-insensitive.
  final List<String>? allowedDomains;

  const EmailValidatorUtil({
    required this.requiredMessage,
    required this.invalidMessage,
    required this.domainMessage,
    this.allowedDomains,
  });

  /// Validates the provided email address.
  ///
  /// Returns:
  ///   - `null` if the email is valid (passes all checks)
  ///   - A non-null error message string if validation fails
  String? validate(String? value) {
    if (value == null || value.trim().isEmpty) {
      return requiredMessage;
    }

    final email = value.trim();

    // Step 1: format validation
    final isValid = email_validator.EmailValidator.validate(email);
    if (!isValid) return invalidMessage;

    // Step 2: domain validation (if provided)
    if (allowedDomains != null && allowedDomains!.isNotEmpty) {
      final domain = email.split('@').last.toLowerCase();

      final isAllowed = allowedDomains!
          .map((d) => d.toLowerCase())
          .contains(domain);

      if (!isAllowed) {
        return domainMessage;
      }
    }

    return null;
  }
}
