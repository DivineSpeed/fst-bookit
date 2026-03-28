import '../config/app_config.dart';

/// User Role Enum representing different user types in the application.
enum UserRoles { teacher, club, admin }

/// Utility for managing user role assignment based on email domain.
class UserRoleUtil {
  // Private constructor to prevent instantiation
  UserRoleUtil._();

  /// Get valid email domains from AppConfig
  static List<String> get validDomains => AppConfig.validEmailDomains;

  /// Map of allowed email domains to their assigned roles
  /// - Teachers: @fst.utm.tn
  /// - Clubs: @etudiant-fst.utm.tn
  /// - Admin: Assigned from backend API (not by email domain)
  static final Map<String, UserRoles> _domainToRoleMap = {
    AppConfig.validEmailDomains[0]: UserRoles.teacher,
    AppConfig.validEmailDomains[1]: UserRoles.club,
  };

  /// Extract domain (assumes valid email format)
  static String _getDomain(String email) {
    return email.split('@').last.toLowerCase();
  }

  /// Assign role based on domain
  static UserRoles assignRole({required String email}) {
    final domain = _getDomain(email);
    return _domainToRoleMap[domain]!;
    // Use ! because validation is guaranteed upstream
  }

  static bool isTeacher({required String email}) =>
      assignRole(email: email) == UserRoles.teacher;

  static bool isStudent({required String email}) =>
      assignRole(email: email) == UserRoles.club;
}
