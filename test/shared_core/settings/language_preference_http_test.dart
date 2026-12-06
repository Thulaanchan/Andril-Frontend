import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/app/themes/shared_core/components/m2_buttons.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/shared_core/language_selection/data/repositories/account_language_preference_repository.dart';
import 'package:andril_mobile/shared_core/language_selection/domain/repositories/language_preference_repository.dart';
import 'package:andril_mobile/shared_core/settings/screens/language_settings_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../authentication/foundation_fakes.dart';

class _BackendSessionSource extends FakeSessionSource
    implements BackendSessionSource {
  _BackendSessionSource()
      : super(
          restored: const SessionEvent(
            SessionEventKind.initial,
            subject: 'lang-subject',
          ),
        );

  @override
  BackendCredential? get backendCredential => BackendCredential(
        'lang-subject',
        'controlled.jwt.token',
        emailConfirmed: true,
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      );

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _InMemoryLocalCache implements LanguagePreferenceRepository {
  String? saved;

  @override
  Future<String?> getSavedLanguage() async => saved;

  @override
  Future<void> saveLanguage(String languageCode) async {
    saved = languageCode;
  }
}

class _LanguageAdapter implements HttpClientAdapter {
  String language = 'ta';
  bool isStored = true;
  int getCount = 0;
  int patchCount = 0;
  Map<String, dynamic>? lastPatchBody;
  String? lastAuthHeader;
  String? lastCacheControl;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastAuthHeader = options.headers['Authorization'] as String?;
    lastCacheControl = options.headers['Cache-Control'] as String?;
    if (options.uri.path.endsWith('/api/v1/account/preferences/language')) {
      if (options.method == 'GET') {
        getCount++;
      } else if (options.method == 'PATCH') {
        patchCount++;
        final raw = options.data;
        lastPatchBody =
            (raw is String ? jsonDecode(raw) : raw) as Map<String, dynamic>;
        language = lastPatchBody!['language'] as String;
        isStored = true;
      }
    }
    return ResponseBody.fromBytes(
      Uint8List.fromList(utf8.encode(jsonEncode({
        'language': language,
        'isStored': isStored,
      }))),
      200,
      headers: const <String, List<String>>{
        'content-type': ['application/json; charset=utf-8'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test(
      'AccountLanguagePreferenceRepository reads and patches /api/v1/account/preferences/language and falls back when unauthenticated',
      () async {
    final session = SessionController(_BackendSessionSource());
    addTearDown(session.dispose);
    await session.start();
    final adapter = _LanguageAdapter();
    final api = AndrilApiClient(
      AppConfig.fromValues(
        environment: 'testing',
        supabaseUrl: 'https://synthetic.supabase.co',
        publicKey: 'sb_publishable_synthetic',
        apiBaseUrl: 'https://api.example.invalid',
      ),
      session,
      adapter: adapter,
    );
    final cache = _InMemoryLocalCache();
    final repo = AccountLanguagePreferenceRepository(
      api: api,
      session: session,
      localCache: cache,
      mode: 'settings',
    );

    expect(await repo.getSavedLanguage(), 'ta');
    expect(adapter.getCount, 1);
    expect(adapter.lastAuthHeader, 'Bearer controlled.jwt.token');
    expect(adapter.lastCacheControl, 'no-store');
    expect(cache.saved, 'ta');

    await repo.saveLanguage('si');
    expect(adapter.patchCount, 1);
    expect(adapter.lastPatchBody, {'language': 'si', 'mode': 'settings'});
    expect(cache.saved, 'si');

    // Unauthenticated fallback reads from local cache without hitting backend.
    final signedOutSession = SessionController(FakeSessionSource());
    await signedOutSession.start();
    final fallbackRepo = AccountLanguagePreferenceRepository(
      api: api,
      session: signedOutSession,
      localCache: cache,
    );
    expect(await fallbackRepo.getSavedLanguage(), 'si');
    expect(adapter.getCount, 1);
  });

  testWidgets('LanguageSettingsScreen loads and updates language via HTTP',
      (tester) async {
    final session = SessionController(_BackendSessionSource());
    addTearDown(session.dispose);
    await session.start();
    final adapter = _LanguageAdapter();
    final api = AndrilApiClient(
      AppConfig.fromValues(
        environment: 'testing',
        supabaseUrl: 'https://synthetic.supabase.co',
        publicKey: 'sb_publishable_synthetic',
        apiBaseUrl: 'https://api.example.invalid',
      ),
      session,
      adapter: adapter,
    );
    final repo = AccountLanguagePreferenceRepository(
      api: api,
      session: session,
      localCache: _InMemoryLocalCache(),
      mode: 'settings',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: LanguageSettingsScreen(
          session: session,
          repository: repo,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(adapter.getCount, 1);
    await tester.tap(find.text('සිංහල'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(M2PrimaryButton));
    await tester.tap(find.byType(M2PrimaryButton));
    await tester.pumpAndSettle();

    expect(adapter.patchCount, 1);
    expect(adapter.lastPatchBody, {'language': 'si', 'mode': 'settings'});
    await tester.pumpWidget(const SizedBox());
    session.dispose();
  });
}
