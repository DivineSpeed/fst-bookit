/// Name validator utility for first name, last name, etc.
///
/// Validates:
/// - required (non-null, non-empty)
/// - minimum length (default 2)
/// - valid characters (letters, spaces, hyphens, apostrophes)
class NameValidatorUtil {
  final String requiredMessage;
  final String minLengthMessage;
  final String invalidCharactersMessage;
  final int minLength;

  const NameValidatorUtil({
    required this.requiredMessage,
    required this.minLengthMessage,
    required this.invalidCharactersMessage,
    this.minLength = 2,
  });

  /// Validates [value]. Returns `null` when valid, otherwise returns
  /// a localized/consumer-provided error message.
  String? validate(String? value) {
    if (value == null || value.trim().isEmpty) {
      return requiredMessage;
    }

    final name = value.trim();

    if (name.length < minLength) {
      return minLengthMessage;
    }

    // Allow letters (including Unicode), spaces, hyphens, and apostrophes
    // Examples: "Mary", "Jean-Claude", "O'Brien", "José"
    final validPattern = RegExp(r"^[\p{L}\s\-']+$", unicode: true);
    if (!validPattern.hasMatch(name)) {
      return invalidCharactersMessage;
    }

    return null;
  }
}
