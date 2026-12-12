import 'dart:io';

import 'package:andril_mobile/app/themes/common/chat_theme.dart' show LearningChatTheme;
import 'package:andril_mobile/features/common/audio_calls/presentation/screens/outgoing_audio_call_screen.dart';
import 'package:andril_mobile/features/common/chat/domain/group_chat_models.dart';
import 'package:andril_mobile/features/common/chat/domain/module_config.dart';
import 'package:andril_mobile/features/common/chat/presentation/screens/group_chat_screens.dart';
import 'package:andril_mobile/features/common/notifications/domain/notification_request_context.dart';
import 'package:andril_mobile/features/common/notifications/presentation/screens/notifications_unavailable_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../shared_core/onboarding/visual_test_font.dart';
import 'preview_capture.dart';

const _banner = 'TEST FIXTURE — shared services preview';

const _learningModule = AndrilModuleConfig.learning;

void main() {
  setUpAll(loadVisualTestFont);

  Future<void> cap(WidgetTester tester, String file, Widget child) async {
    await captureMilestone08Preview(
      tester: tester,
      fileName: file,
      child: child,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const LearningChatTheme().primary),
      ),
      banner: _banner,
    );
    expect(
      File('${milestone08PreviewDirectory().path}${Platform.pathSeparator}$file')
          .existsSync(),
      isTrue,
    );
  }

  testWidgets('chat list and conversation unavailable', (tester) async {
    await cap(
      tester,
      'group_chat_list_unavailable.png',
      const GroupChatsScreen(moduleConfig: _learningModule),
    );
    await cap(
      tester,
      'group_chat_conversation_unavailable.png',
      const GroupConversationScreen(moduleConfig: _learningModule),
    );
    await cap(
      tester,
      'group_chat_list_preview_fixture.png',
      const GroupChatsScreen(
        moduleConfig: _learningModule,
        state: GroupChatSurfaceState.content,
        previewMode: true,
        previewMembershipAuthorized: true,
        groups: const [
          GroupChatPreview(
            id: 'group_fixture_01',
            moduleType: AndrilModuleType.learning,
            groupKind: AndrilGroupKind.classroom,
            name: 'Fixture Study Circle',
            participantCount: 4,
            unreadCount: 2,
          ),
        ],
      ),
    );
  });

  testWidgets('notifications and calling unavailable', (tester) async {
    await cap(
      tester,
      'notifications_learning_unavailable.png',
      const NotificationsUnavailableScreen(module: NotificationModule.learning),
    );
    final callScope = ValueNotifier<AudioCallPresentationScope?>(
      const AudioCallPresentationScope(
        moduleType: AndrilModuleType.learning,
        callerDisplayName: 'Fixture Caller',
        recipientDisplayName: 'Fixture Peer',
        recipientAvatarAsset: 'assets/profile/maya_avatar.webp',
      ),
    );
    addTearDown(callScope.dispose);
    await cap(
      tester,
      'outgoing_audio_call_unavailable_fixture.png',
      OutgoingAudioCallScreen.preview(
        moduleType: AndrilModuleType.learning,
        scope: callScope,
        state: OutgoingAudioCallState.unavailable,
      ),
    );
  });
}