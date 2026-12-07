import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/core/widgets/feedback/andril_access_denied_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../shared_core/authentication/foundation_fakes.dart';

void main() {
  test('AppConfig.fromValues validates HTTPS origins and builds storageNamespace', () {
    final cfg = AppConfig.fromValues(
      environment: 'staging',
      supabaseUrl: 'https://proj.supabase.co',
      publicKey: 'sb_publishable_test',
      apiBaseUrl: 'https://api.andril.example',
    );
    expect(cfg.storageNamespace, 'andril.auth.v1.staging.proj.supabase.co');
    expect(
      () => AppConfig.fromValues(
        environment: 'production',
        supabaseUrl: 'http://insecure.supabase.co',
        publicKey: 'sb_publishable_test',
        apiBaseUrl: 'https://api.andril.example',
      ),
      throwsA(isA<ConfigurationException>()),
    );
  });

  test('SessionController invokes private state clearers on sign-out', () async {
    final source = FakeSessionSource(
      restored: const SessionEvent(SessionEventKind.initial, subject: 'sub-1'),
    );
    final controller = SessionController(source);
    await controller.start();
    expect(controller.phase, SessionPhase.signedIn);

    var cleared = 0;
    controller.registerPrivateStateClearer(() => cleared++);
    source.signals.add(const SessionEvent(SessionEventKind.signedOut));
    await flushSessionWork();
    expect(controller.phase, SessionPhase.signedOut);
    expect(cleared, 1);
    controller.dispose();
  });

  testWidgets('AndrilAccessDeniedView renders state copy and callbacks',
      (tester) async {
    var retried = 0;
    var switched = 0;
    var returned = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AndrilAccessDeniedView(
            moduleName: 'Hobbies',
            state: AndrilAccessState.unavailable,
            accentColor: Colors.teal,
            onRetry: () => retried++,
            onSwitchModule: () => switched++,
            onReturn: () => returned++,
          ),
        ),
      ),
    );
    expect(find.text('Hobbies temporarily unavailable'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.tap(find.text('Switch Module'));
    await tester.tap(find.text('Return'));
    expect(retried, 1);
    expect(switched, 1);
    expect(returned, 1);
  });
}
