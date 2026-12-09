import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/shared_core/account/data/account_repository.dart';
import 'package:andril_mobile/shared_core/settings/screens/privacy_settings_screen.dart';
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
            subject: 'privacy-subject',
          ),
        );

  @override
  BackendCredential? get backendCredential => BackendCredential(
        'privacy-subject',
        'controlled.jwt.token',
        emailConfirmed: true,
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      );

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _PrivacyAdapter implements HttpClientAdapter {
  bool ghostMode = false;
  bool allowFriendRequests = true;
  bool showActiveModule = true;
  int putCount = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.uri.path.endsWith('/api/v1/account/privacy') &&
        options.method == 'PUT') {
      putCount++;
      final raw = options.data;
      final data = (raw is String ? jsonDecode(raw) : raw) as Map<String, dynamic>;
      ghostMode = data['ghostModeEnabled'] as bool;
      allowFriendRequests = data['allowFriendRequests'] as bool;
      showActiveModule = data['showActiveModule'] as bool;
    }
    return ResponseBody.fromBytes(
      Uint8List.fromList(utf8.encode(jsonEncode({
        'profileDiscoverability': 'connections',
        'ghostModeEnabled': ghostMode,
        'directMessagingPolicy': 'connections',
        'allowFriendRequests': allowFriendRequests,
        'showActiveModule': showActiveModule,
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
  testWidgets('PrivacySettingsScreen loads and updates privacy via HTTP',
      (tester) async {
    final session = SessionController(_BackendSessionSource());
    await session.start();

    final adapter = _PrivacyAdapter();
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
    final repo = AccountRepository(api);

    await tester.pumpWidget(
      MaterialApp(
        home: PrivacySettingsScreen(
          session: session,
          accountRepository: repo,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('account-privacy-controls-card')),
        findsOneWidget);
    expect(find.text('connections'), findsNWidgets(2));

    final ghostSwitch = find.byKey(const ValueKey('switch-ghost-mode'));
    await tester.ensureVisible(ghostSwitch);
    await tester.tap(ghostSwitch);
    await tester.pumpAndSettle();

    expect(adapter.putCount, 1);
    expect(adapter.ghostMode, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    session.dispose();
  });
}
