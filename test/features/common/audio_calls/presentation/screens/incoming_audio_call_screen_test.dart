import 'dart:ui' as ui;

import 'package:andril_mobile/features/common/audio_calls/presentation/screens/incoming_audio_call_screen.dart';
import 'package:andril_mobile/features/common/audio_calls/presentation/screens/outgoing_audio_call_screen.dart';
import 'package:andril_mobile/features/common/chat/domain/module_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ValueNotifier<AudioCallPresentationScope?> scope;
  var accepted = 0;
  var declined = 0;
  var permissionRequests = 0;
  var returned = 0;

  AudioCallPresentationScope fixture({
    AndrilModuleType module = AndrilModuleType.hobbies,
    String caller = 'Current profile',
    String recipient = 'Nila',
  }) =>
      AudioCallPresentationScope(
        moduleType: module,
        callerDisplayName: caller,
        recipientDisplayName: recipient,
        recipientAvatarAsset: switch (module) {
          AndrilModuleType.learning => 'assets/profile/maya_avatar.webp',
          AndrilModuleType.hobbies => 'assets/profile/nila_avatar.png',
          AndrilModuleType.social => 'assets/profile/ava_avatar.webp',
        },
      );

  Future<void> mount(
    WidgetTester tester, {
    AndrilModuleType module = AndrilModuleType.hobbies,
    IncomingAudioCallState? state = IncomingAudioCallState.incoming,
  }) async {
    final callbacks = (
      onAccept: () => accepted++,
      onDecline: () => declined++,
      onRequestPermission: () => permissionRequests++,
      onReturnToChat: () => returned++,
    );
    final screen = state == null
        ? IncomingAudioCallScreen(
            moduleType: module,
            scope: scope,
            onAccept: callbacks.onAccept,
            onDecline: callbacks.onDecline,
            onRequestPermission: callbacks.onRequestPermission,
            onReturnToChat: callbacks.onReturnToChat,
          )
        : IncomingAudioCallScreen.preview(
            moduleType: module,
            scope: scope,
            state: state,
            onAccept: callbacks.onAccept,
            onDecline: callbacks.onDecline,
            onRequestPermission: callbacks.onRequestPermission,
            onReturnToChat: callbacks.onReturnToChat,
          );
    await tester.pumpWidget(MaterialApp(home: screen));
    await tester.pump(const Duration(milliseconds: 50));
  }

  setUp(() {
    scope = ValueNotifier<AudioCallPresentationScope?>(fixture());
    accepted = 0;
    declined = 0;
    permissionRequests = 0;
    returned = 0;
  });
  tearDown(() => scope.dispose());

  testWidgets('incoming view uses prototype caller hierarchy and actions',
      (tester) async {
    await mount(tester);
    expect(find.text('VOICE CALL'), findsOneWidget);
    expect(find.text('Nila'), findsOneWidget);
    expect(find.text('Incoming call'), findsOneWidget);
    expect(find.text('Nila is calling you'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(find.byKey(const Key('incoming-audio-call-return')), findsOneWidget);
    expect(
        find.byKey(const Key('incoming-audio-call-decline')), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Accept incoming audio call'));
    expect(accepted, 1);
    await tester.tap(find.byKey(const Key('incoming-audio-call-decline')));
    expect(declined, 1);
  });

  testWidgets('incoming status is announced and marks preview only',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await mount(tester);
    final data = tester
        .getSemantics(find.byKey(const Key('incoming-audio-call-status')))
        .getSemanticsData();
    expect(data.flagsCollection.isLiveRegion, isTrue);
    expect(
        data.label, contains('Hobbies audio call from Nila. Incoming call.'));
    expect(data.label, contains('Preview only; no call is being placed.'));
    semantics.dispose();
  });

  testWidgets('permission-required state exposes permission action',
      (tester) async {
    await mount(tester, state: IncomingAudioCallState.permissionRequired);
    expect(find.text('Permission required'), findsOneWidget);
    expect(find.text('Allow microphone access to answer this call.'),
        findsOneWidget);
    expect(find.text('Nila'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Request microphone permission'));
    expect(permissionRequests, 1);
  });

  testWidgets('denied permission and errors stay generic', (tester) async {
    await mount(tester, state: IncomingAudioCallState.permissionDenied);
    expect(find.text('Permission denied'), findsOneWidget);
    expect(find.text('Nila'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await mount(tester, state: IncomingAudioCallState.error);
    expect(find.text('Call could not be answered'), findsOneWidget);
    expect(find.text('Nila'), findsNothing);
  });

  testWidgets('production construction fails closed', (tester) async {
    await mount(tester, state: null);
    expect(find.text('Incoming calls unavailable'), findsOneWidget);
    expect(find.text('Production calling is unavailable.'), findsOneWidget);
    expect(find.text('Current profile'), findsNothing);
    expect(find.text('Nila'), findsNothing);
    final accept = tester.getSemantics(
      find.bySemanticsLabel('Accept incoming audio call'),
    );
    expect(
      accept.getSemanticsData().flagsCollection.isEnabled,
      ui.Tristate.isFalse,
    );
  });

  testWidgets('logout invalidates caller content and actions', (tester) async {
    await mount(tester);
    scope.value = null;
    await tester.pump();
    expect(find.text('Incoming calls unavailable'), findsOneWidget);
    expect(find.text('Nila'), findsNothing);
    await tester.tap(find.byKey(const Key('incoming-audio-call-return')));
    expect(returned, 1);
    await tester.tap(find.byKey(const Key('incoming-audio-call-decline')));
    expect(declined, 0);
  });

  testWidgets('profile replacement cannot reuse previous caller',
      (tester) async {
    await mount(tester);
    scope.value = fixture(recipient: 'Replacement profile');
    await tester.pump();
    expect(find.text('Incoming calls unavailable'), findsOneWidget);
    expect(find.text('Nila'), findsNothing);
    expect(find.text('Replacement profile'), findsNothing);
    expect(accepted, 0);
  });

  testWidgets('cross-module scope is denied', (tester) async {
    scope.value = fixture(module: AndrilModuleType.learning);
    await mount(tester);
    expect(find.text('Incoming calls unavailable'), findsOneWidget);
    expect(find.text('Nila'), findsNothing);
  });

  testWidgets('pulse respects reduced-motion preference', (tester) async {
    tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(
      tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );
    await mount(tester);
    await tester.pump(const Duration(seconds: 1));
    final pulse = tester.widget<AnimatedBuilder>(
      find.byKey(const Key('audio-call-pulse')),
    );
    expect((pulse.animation as Animation<double>).value, 0);
  });

  testWidgets('uses the existing module avatar asset for all themes',
      (tester) async {
    for (final module in AndrilModuleType.values) {
      await tester.pumpWidget(const SizedBox.shrink());
      scope.value = fixture(module: module);
      await mount(tester, module: module);
      expect(find.byType(Image), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('fits compact viewport without layout overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await mount(tester);
    expect(tester.takeException(), isNull);
  });
}
