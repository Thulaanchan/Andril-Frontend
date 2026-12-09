import 'package:andril_mobile/features/common/chat/domain/module_config.dart';
import 'package:andril_mobile/features/common/audio_calls/presentation/screens/call_experience_screen.dart';
import 'package:andril_mobile/features/common/audio_calls/presentation/screens/outgoing_audio_call_screen.dart';
import 'package:andril_mobile/features/common/audio_calls/presentation/screens/video_call_lobby_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final modules = AndrilModuleType.values;
  ValueNotifier<AudioCallPresentationScope?> scope(AndrilModuleType module) =>
      ValueNotifier(AudioCallPresentationScope(
        moduleType: module,
        callerDisplayName: 'Caller',
        recipientDisplayName: 'Recipient',
        recipientAvatarAsset: 'assets/profile/ava_avatar.webp',
      ));

  for (final module in modules) {
    testWidgets(
        'active audio/video is scoped and preview controls work: $module',
        (tester) async {
      final context = scope(module);
      await tester.pumpWidget(MaterialApp(
          home: ActiveAudioCallScreen.preview(
              moduleType: module, scope: context)));
      expect(find.text('VOICE CALL'), findsOneWidget);
      expect(find.text('Recipient'), findsOneWidget);
      await tester.tap(find.byTooltip('Mute microphone'));
      await tester.pump();
      expect(find.byTooltip('Unmute microphone'), findsOneWidget);
      await tester.tap(find.byTooltip('Return to chat'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('return-to-call-banner')), findsOneWidget);
      await tester.tap(find.byKey(const Key('return-to-call-banner')));
      await tester.pumpAndSettle();
      await tester.pumpWidget(MaterialApp(
          home: ActiveVideoCallScreen.preview(
              moduleType: module, scope: context)));
      expect(find.text('VIDEO CALL'), findsOneWidget);
      await tester.tap(find.byTooltip('Turn camera off'));
      await tester.pump();
      expect(find.byTooltip('Turn camera on'), findsOneWidget);
      await tester.tap(find.byTooltip('Flip to rear camera'));
      await tester.pump();
      expect(find.byTooltip('Flip to front camera'), findsOneWidget);
      await tester.tap(find.byTooltip('End call'));
      await tester.pump();
      expect(find.text('Call ended'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      context.dispose();
    });

    testWidgets('video lobby buttons and production fail closed: $module',
        (tester) async {
      final context = scope(module);
      var accepts = 0, rejects = 0;
      await tester.pumpWidget(MaterialApp(
          home: IncomingVideoCallScreen.preview(
              moduleType: module,
              scope: context,
              state: VideoLobbyState.incoming,
              onAccept: () => accepts++,
              onDecline: () => rejects++)));
      await tester.tap(find.byTooltip('Accept video call'));
      await tester.tap(find.byTooltip('Decline video call'));
      expect(accepts, 1);
      expect(rejects, 1);
      await tester.pumpWidget(MaterialApp(
          home: OutgoingVideoCallScreen(moduleType: module, scope: context)));
      expect(find.text('Video calling unavailable'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      context.dispose();
    });
  }

  testWidgets('profile replacement removes active call content',
      (tester) async {
    final context = scope(AndrilModuleType.social);
    await tester.pumpWidget(MaterialApp(
        home: ActiveVideoCallScreen.preview(
            moduleType: AndrilModuleType.social, scope: context)));
    context.value = const AudioCallPresentationScope(
        moduleType: AndrilModuleType.learning,
        callerDisplayName: 'Other',
        recipientDisplayName: 'Private',
        recipientAvatarAsset: 'x');
    await tester.pump();
    expect(find.text('Calling unavailable'), findsOneWidget);
    expect(find.text('Recipient'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    context.dispose();
  });
}
