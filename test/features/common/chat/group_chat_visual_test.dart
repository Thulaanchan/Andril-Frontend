import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:andril_mobile/features/common/chat/domain/module_config.dart';
import 'package:andril_mobile/features/common/chat/domain/group_chat_models.dart';
import 'package:andril_mobile/features/common/chat/presentation/screens/group_chat_screens.dart';

GroupChatPreview reviewGroup(AndrilModuleConfig module) {
  final names = [
    'AI Agentic',
    'Photography Enthusiasts Club',
    'The Butterfly Effect'
  ];
  final speakers = switch (module.type) {
    AndrilModuleType.learning => ['Maya', 'Arun'],
    AndrilModuleType.hobbies => ['Nila', 'Ravi'],
    AndrilModuleType.social => ['Ava', 'Aira'],
  };
  return GroupChatPreview(
      id: 'review-${module.type.name}',
      moduleType: module.type,
      groupKind: GroupChatScope.forModule(module.type).groupKind,
      name: names[module.type.index],
      participantCount: 3,
      unreadCount: 2,
      participants: [
        for (final name in speakers)
          GroupChatParticipantPreview(
              groupId: 'review-${module.type.name}',
              moduleType: module.type,
              displayName: name,
              avatarAsset: switch (name) {
                'Maya' => 'assets/profile/maya_avatar.webp',
                'Nila' => 'assets/profile/nila_avatar.png',
                'Ava' => 'assets/profile/ava_avatar.webp',
                'Aira' => 'assets/profile/aira_avatar.png',
                _ => null
              })
      ],
      messages: [
        GroupChatMessagePreview(
            id: 'welcome',
            groupId: 'review-${module.type.name}',
            moduleType: module.type,
            senderName: speakers.first,
            text: switch (module.type) {
              AndrilModuleType.learning =>
                'Shall we compare our agent workflows today?',
              AndrilModuleType.hobbies =>
                'The morning light is perfect for a photo walk.',
              AndrilModuleType.social =>
                'What small moment made you smile today?',
            },
            createdAt: DateTime(2026, 12, 3, 10)),
        GroupChatMessagePreview(
            id: 'reply',
            groupId: 'review-${module.type.name}',
            moduleType: module.type,
            senderName: 'You',
            text: 'That sounds great!',
            createdAt: DateTime(2026, 12, 3, 10, 1),
            isOwnMessage: true),
      ]);
}

void main() {
  setUpAll(() async {
    final emojiFont = File('C:/Windows/Fonts/seguiemj.ttf');
    if (emojiFont.existsSync()) {
      await (FontLoader('ReviewEmoji')
            ..addFont(Future.value(
                ByteData.sublistView(emojiFont.readAsBytesSync()))))
          .load();
    }
    var sdk = File(Platform.resolvedExecutable).parent;
    while (!Directory('${sdk.path}/bin/cache/artifacts/material_fonts')
            .existsSync() &&
        sdk.parent.path != sdk.path) {
      sdk = sdk.parent;
    }
    final folder = '${sdk.path}/bin/cache/artifacts/material_fonts';
    await (FontLoader('Roboto')
          ..addFont(Future.value(ByteData.sublistView(
              File('$folder/roboto-regular.ttf').readAsBytesSync())))
          ..addFont(Future.value(ByteData.sublistView(
              File('$folder/roboto-bold.ttf').readAsBytesSync()))))
        .load();
    await (FontLoader('MaterialIcons')
          ..addFont(Future.value(ByteData.sublistView(
              File('$folder/materialicons-regular.otf').readAsBytesSync()))))
        .load();
  });
  const phase = String.fromEnvironment('GROUP_UI_PHASE', defaultValue: 'after');
  for (final module in AndrilModuleConfig.values) {
    for (final size in [const Size(390, 844), const Size(320, 600)]) {
      for (final conversation in [false, true]) {
        testWidgets(
            '${module.name} ${conversation ? 'conversation' : 'list'} ${size.width}',
            (tester) async {
          final previousShadows = debugDisableShadows;
          debugDisableShadows = false;
          try {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            final group = reviewGroup(module);
            final screen = conversation
                ? GroupConversationScreen(
                    moduleConfig: module,
                    group: group,
                    previewMode: true,
                    previewMembershipAuthorized: true,
                    previewSocialMoodToneEligible:
                        module.type == AndrilModuleType.social,
                    state: GroupChatSurfaceState.content)
                : GroupChatsScreen(
                    moduleConfig: module,
                    groups: [group],
                    previewMode: true,
                    previewMembershipAuthorized: true,
                    state: GroupChatSurfaceState.content);
            await tester.pumpWidget(RepaintBoundary(
                key: const Key('capture'),
                child: MaterialApp(
                    debugShowCheckedModeBanner: false,
                    theme: ThemeData(
                        fontFamily: 'Roboto',
                        fontFamilyFallback: const ['ReviewEmoji'],
                        useMaterial3: true),
                    home: screen)));
            await tester.pumpAndSettle();
            await tester.runAsync(() async {
              await precacheImage(AssetImage(module.defaultPartner.avatarAsset),
                  tester.element(find.byType(Scaffold).first));
            });
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            final boundary = tester.renderObject<RenderRepaintBoundary>(
                find.byKey(const Key('capture')));
            await tester.runAsync(() async {
              final image = await boundary.toImage(pixelRatio: 1);
              final bytes =
                  await image.toByteData(format: ui.ImageByteFormat.png);
              Directory('build/group_chat_final_review')
                  .createSync(recursive: true);
              File('build/group_chat_final_review/${phase}_${module.type.name}_${conversation ? 'conversation' : 'list'}_${size.width.toInt()}x${size.height.toInt()}.png')
                  .writeAsBytesSync(bytes!.buffer.asUint8List());
              image.dispose();
            });
            if (phase == 'after' && conversation) {
              Future<void> capturePanel(String name) async {
                await tester.pumpAndSettle();
                expect(tester.takeException(), isNull);
                final surface = tester.renderObject<RenderRepaintBoundary>(
                    find.byKey(const Key('capture')));
                await tester.runAsync(() async {
                  final image = await surface.toImage(pixelRatio: 1);
                  final data =
                      await image.toByteData(format: ui.ImageByteFormat.png);
                  File('build/group_chat_final_review/after_${module.type.name}_${name}_${size.width.toInt()}x${size.height.toInt()}.png')
                      .writeAsBytesSync(data!.buffer.asUint8List());
                  image.dispose();
                });
              }

              await tester.tap(find.byKey(const Key('group_chat_info_button')));
              await capturePanel('participants');
              Navigator.pop(
                  tester.element(find.byKey(const Key('group_info_name'))));
              await tester.pumpAndSettle();
              await tester.tap(find.byKey(const Key('group_emoji_button')));
              await capturePanel('emoji');
              await tester.tap(find.byKey(const Key('group_emoji_button')));
              await tester.tap(find.byKey(const Key('group_attach_button')));
              await capturePanel('attachments');
              await tester.tap(find.byKey(const Key('group_attach_button')));
              await tester
                  .tap(find.byKey(const Key('group_chat_options_button')));
              await capturePanel('options');
            }
          } finally {
            debugDisableShadows = previousShadows;
          }
        });
      }
    }
  }
}
