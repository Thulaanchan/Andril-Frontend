import '../../../../core/network/api_client/andril_api_client.dart';
import '../../../../core/security/session/session_controller.dart';
import '../../domain/repositories/language_preference_repository.dart';
import 'shared_prefs_language_preference_repository.dart';

/// Account-backed [LanguagePreferenceRepository] that syncs with
/// `/api/v1/account/preferences/language` when an authenticated backend
/// session is active, while keeping [SharedPrefsLanguagePreferenceRepository]
/// as local cache and unauthenticated fallback.
class AccountLanguagePreferenceRepository
    implements LanguagePreferenceRepository {
  AccountLanguagePreferenceRepository({
    required AndrilApiClient api,
    required SessionController session,
    LanguagePreferenceRepository? localCache,
    String mode = 'settings',
  })  : _api = api,
        _session = session,
        _localCache = localCache ?? SharedPrefsLanguagePreferenceRepository(),
        _mode = mode;

  final AndrilApiClient _api;
  final SessionController _session;
  final LanguagePreferenceRepository _localCache;
  final String _mode;

  static const Set<String> _supportedCodes = {'en', 'ta', 'si'};

  @override
  Future<String?> getSavedLanguage() async {
    final backendSession = _session.backendSession;
    if (backendSession != null) {
      try {
        final dto = await _api.getAccountLanguagePreference(backendSession);
        final isStored = dto['isStored'] == true;
        final language = dto['language'];
        if (isStored &&
            language is String &&
            _supportedCodes.contains(language)) {
          await _localCache.saveLanguage(language);
          return language;
        }
      } catch (_) {
        // Fall back to cached local selection when backend read is unavailable.
      }
    }
    return _localCache.getSavedLanguage();
  }

  @override
  Future<void> saveLanguage(String languageCode) async {
    await _localCache.saveLanguage(languageCode);
    final backendSession = _session.backendSession;
    if (backendSession != null && _supportedCodes.contains(languageCode)) {
      await _api.updateAccountLanguagePreference(
        backendSession,
        language: languageCode,
        mode: _mode,
      );
    }
  }
}
