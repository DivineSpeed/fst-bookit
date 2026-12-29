import '../services/cache_service.dart';

/// Repository for cache-related operations used by feature view models.
class CacheRepository {
  final CacheService _cacheService;

  CacheRepository({required CacheService cacheService})
    : _cacheService = cacheService;

  static const String _rememberedEmailKey = 'remembered_email';

  /// Stores or clears the remembered user email based on [rememberMe].
  ///
  /// When [rememberMe] is true, the email is cached and the remember flag is set.
  /// When [rememberMe] is false, the email is removed and the remember flag is unset.
  Future<bool> cacheUserEmail({
    required String email,
    required bool rememberMe,
  }) async {
    try {
      if (rememberMe) {
        await _cacheService.setString(key: _rememberedEmailKey, value: email);
      } else {
        await _cacheService.remove(key: _rememberedEmailKey);
      }

      return true;
    } catch (_) {
      return false;
    }
  }

  /// Retrieves the cached remembered email if available.
  String? getCachedUserEmail() {
    return _cacheService.getString(key: _rememberedEmailKey);
  }
}
