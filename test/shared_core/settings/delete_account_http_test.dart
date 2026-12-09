import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/shared_core/account/data/account_repository.dart';
import 'package:andril_mobile/shared_core/settings/screens/delete_account_screen.dart';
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
            subject: 'lifecycle-subject',
          ),
        );

  @override
  BackendCredential? get backendCredential => BackendCredential(
        'lifecycle-subject',
        'controlled.jwt.token',
        emailConfirmed: true,
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      );

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _LifecycleAdapter implements HttpClientAdapter {
  String state = 'active';
  int revision = 1;
  String? lastOperation;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.method == 'POST') {
      lastOperation = options.uri.path.split('/').last;
      revision++;
      if (lastOperation == 'deactivate') state = 'deactivated';
      if (lastOperation == 'reactivate') state = 'active';
      if (lastOperation == 'delete') state = 'pending_deletion';
    }
    return ResponseBody.fromBytes(
      Uint8List.fromList(utf8.encode(jsonEncode({
        'state': state,
        'revision': revision,
        'changedAtUtc': '2026-12-06T18:00:00Z',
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
  testWidgets(
      'DeleteAccountScreen loads lifecycle and transitions deactivate/reactivate via HTTP',
      (tester) async {
    final session = SessionController(_BackendSessionSource());
    await session.start();

    final adapter = _LifecycleAdapter();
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
        home: DeleteAccountScreen(
          session: session,
          accountRepository: repo,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('account-lifecycle-card')), findsOneWidget);
    expect(find.text('Lifecycle: active'), findsOneWidget);

    final deactivateBtn =
        find.byKey(const ValueKey('deactivate-account-button'));
    await tester.ensureVisible(deactivateBtn);
    await tester.tap(deactivateBtn);
    await tester.pumpAndSettle();

    expect(adapter.lastOperation, 'deactivate');
    expect(find.text('Lifecycle: deactivated'), findsOneWidget);

    final reactivateBtn =
        find.byKey(const ValueKey('reactivate-account-button'));
    await tester.ensureVisible(reactivateBtn);
    await tester.tap(reactivateBtn);
    await tester.pumpAndSettle();

    expect(adapter.lastOperation, 'reactivate');
    expect(find.text('Lifecycle: active'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    session.dispose();
  });
}
