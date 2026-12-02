import 'package:andril_mobile/features/common/audio_calls/presentation/screens/outgoing_audio_call_screen.dart';
import 'package:andril_mobile/features/common/chat/domain/module_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ValueNotifier<AudioCallPresentationScope?> scope;
  var canceled = 0;

  AudioCallPresentationScope fixtureScope({
    AndrilModuleType module = AndrilModuleType.social,
    String caller = 'Dating profile',
    String recipient = 'Matched profile',
  }) =>
      AudioCallPresentationScope(
        moduleType: module,
        callerDisplayName: caller,
        recipientDisplayName: recipient,
      );

  Future<void> mount(
    WidgetTester tester, {
    required OutgoingAudioCallState state,
    AndrilModuleType module = AndrilModuleType.social,
  }) async {
    await tester.pumpWidget(MaterialApp(
      home: OutgoingAudioCallScreen(
        moduleType: module,
        scope: scope,
        state: state,
        onCancel: () => canceled++,
      ),
    ));
  }

  setUp(() {
    scope = ValueNotifier<AudioCallPresentationScope?>(fixtureScope());
    canceled = 0;
  });

  tearDown(() => scope.dispose());

  testWidgets('preparing preview is module scoped and cancelable',
      (tester) async {
    await mount(tester, state: OutgoingAudioCallState.preparing);

    expect(find.text('Dating audio call'), findsOneWidget);
    expect(find.text('Preparing call'), findsOneWidget);
    expect(find.text('Dating profile  →  Matched profile'), findsOneWidget);
    expect(find.textContaining('Preview only'), findsOneWidget);
    await tester.tap(find.byKey(const Key('audio-call-cancel')));
    expect(canceled, 1);
  });

  testWidgets('ringing preview is announced accessibly', (tester) async {
    final semantics = tester.ensureSemantics();
    await mount(tester, state: OutgoingAudioCallState.ringing);

    expect(find.text('Ringing'), findsOneWidget);
    final statusData = tester
        .getSemantics(find.byKey(const Key('audio-call-status')))
        .getSemanticsData();
    expect(statusData.label, contains('Call status: Ringing.'));
    expect(statusData.flagsCollection.isLiveRegion, isTrue);
    expect(find.bySemanticsLabel('Cancel outgoing audio call'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('permission denial shows safe recovery without participant data',
      (tester) async {
    await mount(tester, state: OutgoingAudioCallState.permissionDenied);

    expect(find.text('Microphone permission denied'), findsOneWidget);
    expect(find.text('Dating profile  →  Matched profile'), findsNothing);
    expect(
        find.text('Allow microphone access in device settings before calling.'),
        findsOneWidget);
  });

  testWidgets('unavailable state never claims to start a call', (tester) async {
    await mount(tester, state: OutgoingAudioCallState.unavailable);

    expect(find.text('Audio calling unavailable'), findsOneWidget);
    expect(
        find.text(
            'Calling is unavailable until secure call services are ready.'),
        findsOneWidget);
    expect(find.textContaining('Dating profile'), findsNothing);
  });

  testWidgets('generic error does not reveal participant or response data',
      (tester) async {
    await mount(tester, state: OutgoingAudioCallState.error);

    expect(find.text('Call could not be prepared'), findsOneWidget);
    expect(find.text('Please return to chat and try again later.'),
        findsOneWidget);
    expect(find.textContaining('Dating profile'), findsNothing);
  });

  testWidgets('missing trusted scope fails closed', (tester) async {
    scope.value = null;
    await mount(tester, state: OutgoingAudioCallState.ringing);

    expect(find.text('Audio calling unavailable'), findsOneWidget);
    expect(find.textContaining('Preview only'), findsNothing);
    expect(find.textContaining('Matched profile'), findsNothing);
  });

  testWidgets('logout or session expiry clears the active participants',
      (tester) async {
    await mount(tester, state: OutgoingAudioCallState.ringing);
    expect(find.textContaining('Dating profile'), findsOneWidget);

    scope.value = null;
    await tester.pump();

    expect(find.text('Audio calling unavailable'), findsOneWidget);
    expect(find.textContaining('Dating profile'), findsNothing);
    expect(find.textContaining('Matched profile'), findsNothing);
    expect(find.textContaining('Preview only'), findsNothing);
  });

  testWidgets('profile replacement invalidates the open call screen',
      (tester) async {
    await mount(tester, state: OutgoingAudioCallState.preparing);
    scope.value = fixtureScope(caller: 'New module profile');
    await tester.pump();

    expect(find.text('Audio calling unavailable'), findsOneWidget);
    expect(find.textContaining('Dating profile'), findsNothing);
    expect(find.textContaining('New module profile'), findsNothing);
  });

  testWidgets('mismatched module scope is denied', (tester) async {
    scope.value = fixtureScope(module: AndrilModuleType.learning);
    await mount(
      tester,
      module: AndrilModuleType.social,
      state: OutgoingAudioCallState.ringing,
    );

    expect(find.text('Audio calling unavailable'), findsOneWidget);
    expect(find.textContaining('Dating profile'), findsNothing);
  });

  testWidgets('layout fits a compact Android viewport', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await mount(tester, state: OutgoingAudioCallState.ringing);

    expect(tester.takeException(), isNull);
    expect(find.text('Preview only · no audio call is being placed'),
        findsOneWidget);
  });
}
