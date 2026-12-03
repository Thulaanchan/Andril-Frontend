import 'package:andril_mobile/features/common/audio_calls/presentation/screens/outgoing_audio_call_screen.dart';
import 'package:andril_mobile/features/common/audio_calls/presentation/widgets/audio_call_shared_widgets.dart';
import 'package:andril_mobile/features/common/chat/domain/module_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ValueNotifier<AudioCallPresentationScope?> scope;
  var canceled = 0;

  AudioCallPresentationScope fixture({
    AndrilModuleType module = AndrilModuleType.social,
    String caller = 'Ava',
    String recipient = 'Maya',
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
    AndrilModuleType module = AndrilModuleType.social,
    OutgoingAudioCallState? state,
  }) async {
    final screen = state == null
        ? OutgoingAudioCallScreen(
            moduleType: module, scope: scope, onCancel: () => canceled++)
        : OutgoingAudioCallScreen.preview(
            moduleType: module,
            scope: scope,
            state: state,
            onCancel: () => canceled++,
          );
    await tester.pumpWidget(MaterialApp(home: screen));
    await tester.pump(const Duration(milliseconds: 50));
  }

  setUp(() {
    scope = ValueNotifier<AudioCallPresentationScope?>(fixture());
    canceled = 0;
  });
  tearDown(() => scope.dispose());

  testWidgets('preview matches call hierarchy and cancel action',
      (tester) async {
    await mount(tester, state: OutgoingAudioCallState.ringing);
    expect(find.text('VOICE CALL'), findsOneWidget);
    expect(find.text('Maya'), findsOneWidget);
    expect(find.text('Calling…'), findsOneWidget);
    expect(find.text('Outgoing call · waiting for Maya'), findsOneWidget);
    expect(find.byKey(const Key('audio-call-return')), findsOneWidget);
    await tester.tap(find.byKey(const Key('audio-call-cancel')));
    expect(canceled, 1);
  });

  testWidgets('ringing preview is live-announced and non-production',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await mount(tester, state: OutgoingAudioCallState.ringing);
    final data = tester
        .getSemantics(find.byKey(const Key('audio-call-status')))
        .getSemanticsData();
    expect(data.flagsCollection.isLiveRegion, isTrue);
    expect(data.label, contains('Dating audio call from Ava to Maya'));
    expect(data.label, contains('Preview only; no call is being placed.'));
    expect(find.bySemanticsLabel('Call action unavailable in preview'),
        findsOneWidget);
    semantics.dispose();
  });

  testWidgets('ring pulse respects reduced-motion preference', (tester) async {
    tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(
        tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await mount(tester, state: OutgoingAudioCallState.ringing);
    await tester.pump(const Duration(seconds: 1));
    final pulse = tester.widget<AnimatedBuilder>(
      find.byKey(const Key('audio-call-pulse')),
    );
    expect((pulse.animation as Animation<double>).value, 0);
  });

  testWidgets('production constructor fails closed and hides identities',
      (tester) async {
    await mount(tester);
    expect(find.text('VOICE CALL'), findsOneWidget);
    expect(find.text('Calling unavailable'), findsOneWidget);
    expect(find.text('Production calling is unavailable.'), findsOneWidget);
    expect(find.text('Ava'), findsNothing);
    expect(find.text('Maya'), findsNothing);
    expect(find.byKey(const Key('audio-call-cancel')), findsOneWidget);
  });

  testWidgets('permission, unavailable and generic errors remain explicit',
      (tester) async {
    for (final state in [
      OutgoingAudioCallState.permissionDenied,
      OutgoingAudioCallState.unavailable,
      OutgoingAudioCallState.error,
    ]) {
      await mount(tester, state: state);
      expect(find.text('Ava'), findsNothing);
      expect(find.text('Maya'), findsNothing);
      expect(find.byKey(const Key('audio-call-cancel')), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('missing session clears module presentation', (tester) async {
    await mount(tester, state: OutgoingAudioCallState.ringing);
    scope.value = null;
    await tester.pump();
    expect(find.text('Calling unavailable'), findsOneWidget);
    expect(find.text('Ava'), findsNothing);
    expect(find.text('Maya'), findsNothing);
  });

  testWidgets('profile replacement invalidates route without reuse',
      (tester) async {
    await mount(tester, state: OutgoingAudioCallState.ringing);
    scope.value = fixture(caller: 'Replacement', recipient: 'Another profile');
    await tester.pump();
    expect(find.text('Calling unavailable'), findsOneWidget);
    expect(find.text('Ava'), findsNothing);
    expect(find.text('Maya'), findsNothing);
    expect(find.text('Another profile'), findsNothing);
  });

  testWidgets('module mismatch denies presentation', (tester) async {
    scope.value = fixture(module: AndrilModuleType.learning);
    await mount(tester,
        module: AndrilModuleType.social, state: OutgoingAudioCallState.ringing);
    expect(find.text('Calling unavailable'), findsOneWidget);
    expect(find.text('Maya'), findsNothing);
  });

  testWidgets('renders original profile assets for all three themes',
      (tester) async {
    for (final module in AndrilModuleType.values) {
      scope.value = fixture(module: module);
      await mount(tester,
          module: module, state: OutgoingAudioCallState.preparing);
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('Maya'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('fits a compact Android viewport without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await mount(tester, state: OutgoingAudioCallState.ringing);
    expect(tester.takeException(), isNull);
    final data = tester
        .getSemantics(find.byKey(const Key('audio-call-status')))
        .getSemanticsData();
    expect(data.label, contains('Preview only; no call is being placed.'));
  });

  for (final module in AndrilModuleType.values) {
    for (final width in [320.0, 390.0]) {
      testWidgets('$module outgoing content is centered at $width',
          (tester) async {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        scope.value = fixture(module: module);
        await mount(tester,
            module: module, state: OutgoingAudioCallState.ringing);
        for (final finder in [
          find.byType(AudioCallVoicePill),
          find.byType(AudioCallRecipientAvatar),
          find.text('Maya'),
          find.text('Calling…'),
          find.text('Outgoing call · waiting for Maya'),
        ]) {
          expect(tester.getCenter(finder).dx, closeTo(width / 2, .5));
        }
        final left =
            tester.getCenter(find.byKey(const Key('audio-call-return'))).dx;
        final right =
            tester.getCenter(find.byKey(const Key('audio-call-cancel'))).dx;
        expect((left + right) / 2, closeTo(width / 2, .5));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
