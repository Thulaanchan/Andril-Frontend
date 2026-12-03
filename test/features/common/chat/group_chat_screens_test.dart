import 'package:andril_mobile/features/common/chat/domain/group_chat_models.dart';
import 'package:andril_mobile/features/common/chat/domain/module_config.dart';
import 'package:andril_mobile/features/common/chat/presentation/screens/group_chat_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

GroupChatPreview _group(AndrilModuleConfig module) {
  final scope = GroupChatScope.forModule(module.type);
  return GroupChatPreview(
    id: 'test-${module.type.name}-group',
    moduleType: module.type,
    groupKind: scope.groupKind,
    name: 'Preview ${scope.label}',
    participantCount: 2,
    participants: [
      GroupChatParticipantPreview(
        groupId: 'test-${module.type.name}-group',
        moduleType: module.type,
        displayName: 'Member fixture',
      ),
    ],
    messages: [
      GroupChatMessagePreview(
        id: 'message-1',
        groupId: 'test-${module.type.name}-group',
        moduleType: module.type,
        senderName: 'Member fixture',
        text: 'Fixture message',
        createdAt: DateTime.utc(2026, 12, 2, 10),
      ),
    ],
  );
}

Widget _app(Widget home) => MaterialApp(home: home);

void main() {
  group('Group Chats fail-closed surfaces', () {
    for (final module in AndrilModuleConfig.values) {
      testWidgets('${module.name} production route remains unavailable',
          (tester) async {
        await tester.pumpWidget(_app(GroupChatsScreen(moduleConfig: module)));

        expect(find.byKey(const Key('group_chat_unavailable')), findsOneWidget);
        expect(find.byKey(const Key('group_chat_list')), findsNothing);
        expect(
            find.text('Preview ${GroupChatScope.forModule(module.type).label}'),
            findsNothing);
      });

      testWidgets('${module.name} preview uses only its canonical group kind',
          (tester) async {
        final group = _group(module);
        await tester.pumpWidget(
          _app(
            GroupChatsScreen(
              moduleConfig: module,
              state: GroupChatSurfaceState.content,
              previewMode: true,
              previewMembershipAuthorized: true,
              groups: [group],
            ),
          ),
        );

        expect(
            find.byKey(const Key('group_chat_preview_banner')), findsOneWidget);
        expect(find.byKey(Key('group_chat_tile_${group.id}')), findsOneWidget);
        expect(find.text(group.name), findsOneWidget);
        expect(
          find.text(
            '${GroupChatScope.forModule(module.type).label} · 2 participants',
          ),
          findsOneWidget,
        );
        expect(find.byKey(const Key('group_chat_unavailable')), findsNothing);
      });
    }

    testWidgets('preview list enters conversation and shows group details',
        (tester) async {
      final group = _group(AndrilModuleConfig.learning);
      await tester.pumpWidget(
        _app(
          GroupChatsScreen(
            moduleConfig: AndrilModuleConfig.learning,
            state: GroupChatSurfaceState.content,
            previewMode: true,
            previewMembershipAuthorized: true,
            groups: [group],
          ),
        ),
      );

      await tester.tap(find.byKey(Key('group_chat_tile_${group.id}')));
      await tester.pumpAndSettle();
      expect(
          find.byKey(const Key('group_conversation_screen')), findsOneWidget);
      expect(find.text('Fixture message'), findsOneWidget);

      await tester.tap(find.byKey(const Key('group_chat_info_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('group_info_name')), findsOneWidget);
      expect(find.byKey(const Key('group_participant_Member fixture')),
          findsOneWidget);
    });

    testWidgets('adjacent messages from one sender share sender heading',
        (tester) async {
      final group = _group(AndrilModuleConfig.learning);
      final messages = [
        ...group.messages,
        GroupChatMessagePreview(
          id: 'message-2',
          groupId: group.id,
          moduleType: AndrilModuleType.learning,
          senderName: 'Member fixture',
          text: 'A follow-up',
          createdAt: DateTime.utc(2026, 12, 2, 10, 2),
        ),
      ];
      await tester.pumpWidget(_app(GroupConversationScreen(
        moduleConfig: AndrilModuleConfig.learning,
        group: group,
        state: GroupChatSurfaceState.content,
        previewMode: true,
        previewMembershipAuthorized: true,
        messages: messages,
      )));
      expect(find.text('Member fixture'), findsOneWidget);
      expect(find.text('Fixture message'), findsOneWidget);
      expect(find.text('A follow-up'), findsOneWidget);
    });

    testWidgets('missing preview membership withholds all group content',
        (tester) async {
      final group = _group(AndrilModuleConfig.hobbies);
      await tester.pumpWidget(
        _app(
          GroupChatsScreen(
            moduleConfig: AndrilModuleConfig.hobbies,
            state: GroupChatSurfaceState.content,
            previewMode: true,
            previewMembershipAuthorized: false,
            groups: [group],
          ),
        ),
      );

      expect(find.byKey(const Key('group_chat_access_denied')), findsOneWidget);
      expect(find.text(group.name), findsNothing);
      expect(find.byKey(Key('group_chat_tile_${group.id}')), findsNothing);
    });

    testWidgets('foreign module group is denied without exposing its name',
        (tester) async {
      final foreign = _group(AndrilModuleConfig.social);
      await tester.pumpWidget(
        _app(
          GroupChatsScreen(
            moduleConfig: AndrilModuleConfig.learning,
            state: GroupChatSurfaceState.content,
            previewMode: true,
            previewMembershipAuthorized: true,
            groups: [foreign],
          ),
        ),
      );

      expect(find.byKey(const Key('group_chat_access_denied')), findsOneWidget);
      expect(find.text(foreign.name), findsNothing);
    });

    testWidgets('untrusted conversation does not render fixtures or composer',
        (tester) async {
      await tester.pumpWidget(
        _app(
          GroupConversationScreen(
            moduleConfig: AndrilModuleConfig.learning,
            group: _group(AndrilModuleConfig.learning),
            state: GroupChatSurfaceState.content,
            previewMode: false,
            previewMembershipAuthorized: true,
            messages: _group(AndrilModuleConfig.learning).messages,
          ),
        ),
      );

      expect(find.byKey(const Key('group_conversation_unavailable')),
          findsOneWidget);
      expect(find.text('Fixture message'), findsNothing);
      expect(find.byKey(const Key('group_message_composer')), findsNothing);
    });

    testWidgets(
        'membership loss clears group messages and draft without revival',
        (tester) async {
      final group = _group(AndrilModuleConfig.learning);
      Widget conversation({required bool authorized}) =>
          GroupConversationScreen(
            moduleConfig: AndrilModuleConfig.learning,
            group: group,
            state: GroupChatSurfaceState.content,
            previewMode: true,
            previewMembershipAuthorized: authorized,
            messages: group.messages,
          );

      await tester.pumpWidget(_app(conversation(authorized: true)));
      expect(find.text('Fixture message'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('group_message_composer')),
        'private draft',
      );

      await tester.pumpWidget(_app(conversation(authorized: false)));
      expect(
          find.byKey(const Key('group_conversation_denied')), findsOneWidget);
      expect(find.text('Fixture message'), findsNothing);

      await tester.pumpWidget(_app(conversation(authorized: true)));
      expect(find.text('Fixture message'), findsNothing);
      expect(find.text('private draft'), findsNothing);
    });

    testWidgets('preview composer and attachments are explicitly local only',
        (tester) async {
      final group = _group(AndrilModuleConfig.hobbies);
      await tester.pumpWidget(
        _app(
          GroupConversationScreen(
            moduleConfig: AndrilModuleConfig.hobbies,
            group: group,
            state: GroupChatSurfaceState.content,
            previewMode: true,
            previewMembershipAuthorized: true,
          ),
        ),
      );

      await tester.enterText(
          find.byKey(const Key('group_message_composer')), 'Local only');
      await tester.tap(find.byKey(const Key('group_send_button')));
      await tester.pumpAndSettle();
      expect(find.text('Local only'), findsOneWidget);
      expect(
          find.byKey(const Key('group_chat_preview_banner')), findsOneWidget);

      await tester.tap(find.byKey(const Key('group_attach_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('group_attach_image_preview')));
      await tester.pumpAndSettle();
      expect(find.text('Local image preview'), findsOneWidget);
      expect(find.text('Image — not uploaded'), findsOneWidget);
    });

    testWidgets('gift preview is gated and never deducts or claims delivery',
        (tester) async {
      final group = _group(AndrilModuleConfig.learning);
      await tester.pumpWidget(
        _app(
          GroupConversationScreen(
            moduleConfig: AndrilModuleConfig.learning,
            group: group,
            state: GroupChatSurfaceState.content,
            previewMode: true,
            previewMembershipAuthorized: true,
          ),
        ),
      );
      expect(find.byKey(const Key('group_gift_button')), findsNothing);

      await tester.pumpWidget(
        _app(
          GroupConversationScreen(
            moduleConfig: AndrilModuleConfig.learning,
            group: group,
            state: GroupChatSurfaceState.content,
            previewMode: true,
            previewMembershipAuthorized: true,
            previewGiftAuthorized: true,
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('group_gift_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('gift_picker_sheet')), findsOneWidget);
      await tester.tap(find.byKey(const Key('gift_tile_0')));
      await tester.pumpAndSettle();
      expect(find.textContaining('No coins were charged'), findsOneWidget);
    });

    testWidgets(
        'MoodTone is Dating-only and requires explicit preview eligibility',
        (tester) async {
      final socialGroup = _group(AndrilModuleConfig.social);
      await tester.pumpWidget(
        _app(
          GroupConversationScreen(
            moduleConfig: AndrilModuleConfig.social,
            group: socialGroup,
            state: GroupChatSurfaceState.content,
            previewMode: true,
            previewMembershipAuthorized: true,
          ),
        ),
      );
      expect(find.byKey(const Key('group_mood_tone_romantic')), findsNothing);

      await tester.pumpWidget(
        _app(
          GroupConversationScreen(
            moduleConfig: AndrilModuleConfig.social,
            group: socialGroup,
            state: GroupChatSurfaceState.content,
            previewMode: true,
            previewMembershipAuthorized: true,
            previewSocialMoodToneEligible: true,
          ),
        ),
      );
      expect(find.byKey(const Key('group_mood_tone_romantic')), findsOneWidget);

      final learningGroup = _group(AndrilModuleConfig.learning);
      await tester.pumpWidget(
        _app(
          GroupConversationScreen(
            moduleConfig: AndrilModuleConfig.learning,
            group: learningGroup,
            state: GroupChatSurfaceState.content,
            previewMode: true,
            previewMembershipAuthorized: true,
            previewSocialMoodToneEligible: true,
          ),
        ),
      );
      expect(find.byKey(const Key('group_mood_tone_romantic')), findsNothing);
    });

    testWidgets(
        'loading, empty, unavailable, denied and error states are distinct',
        (tester) async {
      const module = AndrilModuleConfig.learning;
      await tester.pumpWidget(
        _app(const GroupChatsScreen(
          moduleConfig: module,
          state: GroupChatSurfaceState.loading,
          previewMode: true,
        )),
      );
      expect(find.byKey(const Key('group_chat_loading')), findsOneWidget);

      await tester.pumpWidget(_app(const GroupChatsScreen(
        moduleConfig: module,
        state: GroupChatSurfaceState.empty,
        previewMode: true,
      )));
      expect(find.byKey(const Key('group_chat_empty')), findsOneWidget);

      await tester.pumpWidget(_app(GroupChatsScreen(
        moduleConfig: module,
        state: GroupChatSurfaceState.error,
        previewMode: true,
        onRetry: () {},
      )));
      expect(find.byKey(const Key('group_chat_error')), findsOneWidget);
      expect(find.byKey(const Key('group_chat_retry')), findsOneWidget);

      await tester.pumpWidget(_app(const GroupChatsScreen(
        moduleConfig: module,
        state: GroupChatSurfaceState.accessDenied,
        previewMode: true,
      )));
      expect(find.byKey(const Key('group_chat_access_denied')), findsOneWidget);
    });
  });
}
