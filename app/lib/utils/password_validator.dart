/// Password validator utility.
///
/// Validates:
/// - required (non-null, non-empty)
/// - minimum length (default 8)
/// - at least one uppercase letter
/// - at least one numeric digit
/// - at least one special character
class PasswordValidatorUtil {
  final String requiredMessage;
  final String minLengthMessage;
  final String uppercaseMessage;
  final String numberMessage;
  final String specialCharMessage;
  final int minLength;

  const PasswordValidatorUtil({
    required this.requiredMessage,
    required this.minLengthMessage,
    required this.uppercaseMessage,
    required this.numberMessage,
    required this.specialCharMessage,
    this.minLength = 8,
  });

  /// Validate the provided [value]. Returns `null` if valid, otherwise an
  /// error message (consumer-provided or default).
  String? validate(String? value) {
    if (value == null || value.isEmpty) {
      return requiredMessage;
    }

    if (value.length < minLength) {
      return minLengthMessage;
    }

    // At least one uppercase letter
    final hasUpper = RegExp(r'[A-Z]').hasMatch(value);
    if (!hasUpper) return uppercaseMessage;

    // At least one number
    final hasNumber = RegExp(r'\d').hasMatch(value);
    if (!hasNumber) return numberMessage;

    // At least one special character
    final hasSpecial = RegExp(
      r'[!@#\$%\^&\*()_+\-=[\]{};:\"\\|,.<>\/?~`]',
    ).hasMatch(value);
    if (!hasSpecial) return specialCharMessage;

    return null;
  }
}
