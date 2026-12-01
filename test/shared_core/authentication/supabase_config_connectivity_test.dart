import 'package:andril_mobile/app/dependencies/supabase_bootstrap.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/core/storage/secure/supabase_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _InMemorySecureStore implements SecureKeyValueStore {
  final Map<String, String> _values = {};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }
}

void main() {
  const configuredUrl = String.fromEnvironment('ANDRIL_SUPABASE_URL');

  test(
    'AppConfig and SupabaseBootstrap initialize genuine Supabase SDK with secure storage',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});

      final config = AppConfig.fromEnvironment();
      expect(
        config.supabaseUrl.toString(),
        'https://natnqhjuxvjizgkaqlhp.supabase.co',
      );
      expect(config.publicKey.startsWith('sb_publishable_'), isTrue);
      expect(config.apiBaseUrl.toString(), 'https://localhost:7080');
      expect(config.authRedirectUrl?.toString(), 'andril://auth/callback');
      expect(
        config.googleServerClientId,
        '73958301088-iua3r56g5p4c31gieijefdrs93b3mqle.apps.googleusercontent.com',
      );

      final store = _InMemorySecureStore();
      final storage = SupabaseSecureStorage(
        store: store,
        namespace: config.storageNamespace,
      );
      final bootstrap = SupabaseBootstrap(config: config, storage: storage);
      final controller = await bootstrap.start();
      addTearDown(controller.dispose);
      for (var i = 0;
          i < 20 && controller.phase == SessionPhase.restoring;
          i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }

      expect(controller.phase, SessionPhase.signedOut);
      expect(controller.backendSession, isNull);
      expect(controller.moduleHomeAuthorized, isFalse);

      final runtime = supabaseRuntimeClientsFor(controller);
      expect(runtime, isNotNull);
      expect(runtime!.config.supabaseUrl, config.supabaseUrl);
      expect(storage.hasFailed, isFalse);
    },
    skip: configuredUrl.isEmpty
        ? 'Requires --dart-define-from-file=dart_defines.local.json'
        : false,
  );
}
