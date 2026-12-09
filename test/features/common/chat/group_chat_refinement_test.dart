import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:andril_mobile/features/common/chat/domain/group_chat_models.dart';
import 'package:andril_mobile/features/common/chat/domain/module_config.dart';
import 'package:andril_mobile/features/common/chat/presentation/screens/group_chat_screens.dart';
import 'package:andril_mobile/features/common/chat/presentation/widgets/chat_surface_widgets.dart';
import 'package:andril_mobile/features/common/virtual_gifts/presentation/widgets/gift_picker_sheet.dart';
import 'group_chat_visual_test.dart' show reviewGroup;

Widget conversation(GroupChatPreview group, {bool authorized = true}) =>
    MaterialApp(
        home: GroupConversationScreen(
            moduleConfig: AndrilModuleConfig.forType(group.moduleType),
            group: group,
            previewMode: true,
            previewMembershipAuthorized: authorized,
            previewSocialMoodToneEligible:
                group.moduleType == AndrilModuleType.social,
            state: GroupChatSurfaceState.content));
void main() {
  for (final module in AndrilModuleConfig.values) {
    testWidgets(
        '${module.name} header, participant identity and no call controls at 320',
        (tester) async {
      tester.view.physicalSize = const Size(320, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final group = reviewGroup(module);
      await tester.pumpWidget(conversation(group));
      await tester.pumpAndSettle();
      expect(find.text(group.name), findsOneWidget);
      expect(find.byType(ChatComposerSurface), findsOneWidget);
      expect(find.byKey(const Key('group_chat_preview_banner')), findsNothing);
      expect(find.byType(GiftPickerSheet), findsNothing);
      expect(find.byKey(const Key('group_gift_button')), findsNothing);
      expect(find.byKey(const Key('group_gift_recipients')), findsNothing);
      expect(find.byIcon(Icons.call_outlined), findsNothing);
      expect(find.byIcon(Icons.videocam_outlined), findsNothing);
      expect(find.text(group.participants.first.displayName), findsOneWidget);
      await tester.tap(find.byKey(const Key('group_chat_info_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('group_info_name')), findsOneWidget);
      for (final person in group.participants)
        expect(find.byKey(Key('group_participant_${person.displayName}')),
            findsOneWidget);
      Navigator.pop(tester.element(find.byKey(const Key('group_info_name'))));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('group_chat_options_button')));
      await tester.pumpAndSettle();
      expect(find.text('Group information'), findsOneWidget);
      expect(find.textContaining('call'), findsNothing);
      expect(tester.takeException(), isNull);
    });
    testWidgets('${module.name} search and unread filters preserve group data',
        (tester) async {
      final group = reviewGroup(module);
      await tester.pumpWidget(MaterialApp(
          home: GroupChatsScreen(
              moduleConfig: module,
              previewMode: true,
              previewMembershipAuthorized: true,
              state: GroupChatSurfaceState.content,
              groups: [group])));
      await tester.pumpAndSettle();
      expect(find.byKey(Key('group_unread_${group.id}')), findsOneWidget);
      await tester.tap(find.byKey(const Key('group_filter_unread')));
      await tester.pumpAndSettle();
      expect(find.text(group.name), findsOneWidget);
      await tester.enterText(
          find.byKey(const Key('group_search_input')), 'not a current group');
      await tester.pumpAndSettle();
      expect(find.byKey(Key('group_chat_tile_${group.id}')), findsNothing);
      await tester.enterText(find.byKey(const Key('group_search_input')),
          group.name.toLowerCase());
      await tester.pumpAndSettle();
      expect(find.byKey(Key('group_chat_tile_${group.id}')), findsOneWidget);
    });
  }
  testWidgets(
      'emoji, cancellable attachment menu and file previews reuse private surfaces',
      (tester) async {
    final group = reviewGroup(AndrilModuleConfig.hobbies);
    await tester.pumpWidget(conversation(group));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('group_emoji_button')));
    await tester.pumpAndSettle();
    expect(find.byType(ChatEmojiSurface), findsOneWidget);
    await tester.tap(find.byKey(const Key('group_emoji_😊')));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<TextField>(find.byKey(const Key('group_message_composer')))
            .controller!
            .text,
        '😊');
    await tester.tap(find.byKey(const Key('group_send_button')));
    await tester.pumpAndSettle();
    expect(find.text('😊'), findsOneWidget);
    await tester.tap(find.byKey(const Key('group_attach_button')));
    await tester.pumpAndSettle();
    expect(find.byType(ChatAttachmentSurface), findsOneWidget);
    await tester.tap(find.byKey(const Key('group_attach_button')));
    await tester.pumpAndSettle();
    expect(find.byType(ChatAttachmentSurface), findsNothing);
    expect(find.text('Local file preview'), findsNothing);
    await tester.tap(find.byKey(const Key('group_attach_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('group_attach_file_preview')));
    await tester.pumpAndSettle();
    expect(find.text('Local file preview'), findsOneWidget);
    expect(find.text('File — not uploaded'), findsOneWidget);
  });
  testWidgets(
      'membership revocation closes participant details and clears draft',
      (tester) async {
    final group = reviewGroup(AndrilModuleConfig.learning);
    await tester.pumpWidget(conversation(group));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('group_message_composer')), 'scoped draft');
    await tester.tap(find.byKey(const Key('group_chat_info_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('group_info_name')), findsOneWidget);
    await tester.pumpWidget(conversation(group, authorized: false));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('group_info_name')), findsNothing);
    expect(find.byKey(const Key('group_conversation_denied')), findsOneWidget);
    expect(find.text('scoped draft'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'module change closes previous group details and rejects previous composer callback',
      (tester) async {
    final old = reviewGroup(AndrilModuleConfig.learning);
    await tester.pumpWidget(conversation(old));
    await tester.pumpAndSettle();
    final stale = tester
        .widget<ChatComposerSurface>(find.byType(ChatComposerSurface))
        .onSend;
    await tester.enterText(
        find.byKey(const Key('group_message_composer')), 'old draft');
    await tester.tap(find.byKey(const Key('group_chat_info_button')));
    await tester.pumpAndSettle();
    final next = reviewGroup(AndrilModuleConfig.hobbies);
    await tester.pumpWidget(conversation(next));
    await tester.pumpAndSettle();
    stale();
    await tester.pumpAndSettle();
    expect(find.text(old.name), findsNothing);
    expect(find.text('old draft'), findsNothing);
    expect(find.text(next.name), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
