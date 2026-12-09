import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:andril_mobile/features/common/chat/domain/module_config.dart';
import 'package:andril_mobile/features/common/chat/presentation/screens/andril_chats_list_screen.dart';
import 'package:andril_mobile/features/common/chat/presentation/widgets/andril_profile_avatar.dart';
import 'package:andril_mobile/features/shared/presentation/scaffolds/learning_scaffold.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_bottom_nav_bar.dart';
import 'package:andril_mobile/features/social/home/widgets/social_prototype_navigation.dart';

void main() {
  setUpAll(() async {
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
  const phase =
      String.fromEnvironment('CHAT_ENTRY_PHASE', defaultValue: 'after');
  for (final config in AndrilModuleConfig.values) {
    for (final size in [const Size(390, 844), const Size(320, 600)]) {
      testWidgets('${config.type.name} Chat Entry ${size.width}x${size.height}',
          (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final list = AndrilChatsListScreen(moduleConfig: config);
        final Widget screen = switch (config.type) {
          AndrilModuleType.learning => LearningScaffold(
              currentIndex: 3,
              roundedNavigation: phase == 'after',
              appBar: const PreferredSize(
                  preferredSize: Size.zero, child: SizedBox.shrink()),
              onDestinationSelected: (_) {},
              child: list),
          AndrilModuleType.hobbies => Scaffold(
              body: list,
              bottomNavigationBar: HobbiesBottomNavBar(
                  currentTab: HobbiesNavTab.chat,
                  availableTabs: HobbiesNavTab.values.toSet(),
                  onTabSelected: (_) {})),
          AndrilModuleType.social => Scaffold(
              body: list,
              bottomNavigationBar:
                  SocialPrototypeNavigation(currentIndex: 3, onTap: (_) {})),
        };
        const capture = Key('chat_entry_capture');
        await tester.pumpWidget(RepaintBoundary(
            key: capture,
            child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: ThemeData(
                    useMaterial3: true,
                    fontFamily: 'Roboto',
                    colorScheme:
                        ColorScheme.fromSeed(seedColor: config.theme.primary)),
                home: screen)));
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          final context = tester.element(find.byType(AndrilChatsListScreen));
          for (final asset in [
            'assets/branding/andril_black_logo.png',
            config.defaultPartner.avatarAsset,
            if (config.type == AndrilModuleType.social)
              'assets/profile/ava_avatar.webp'
          ]) {
            await precacheImage(AssetImage(asset), context);
          }
        });
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (phase == 'after') {
          expect(find.text('Chats'), findsOneWidget);
          expect(
              find.text('Continue meaningful conversations.'), findsOneWidget);
          expect(find.byKey(const Key('chat_notification_indicator')),
              findsNothing);
          expect(find.text('MOCK PREVIEW'), findsNothing);
          expect(find.text(config.name), findsNothing);
          expect(find.text('Privacy First'), findsNothing);
          expect(find.byKey(const Key('chat_privacy_card')), findsNothing);
          final bell = tester.widget<IconButton>(
              find.byKey(const Key('chat_notifications_button')));
          expect(bell.style!.backgroundColor!.resolve({}), Colors.transparent);
          expect(
              tester
                  .getSize(find.byKey(const Key('chat_notifications_button')))
                  .shortestSide,
              greaterThanOrEqualTo(48));
          for (final avatar in tester.widgetList<AndrilProfileAvatar>(
              find.byType(AndrilProfileAvatar))) {
            expect(avatar.fillFrame, isTrue);
          }
        }
        final boundary =
            tester.renderObject<RenderRepaintBoundary>(find.byKey(capture));
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 1);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final folder = Directory('build/chat_entry_review')
            ..createSync(recursive: true);
          File('${folder.path}/${phase}_${config.type.name}_${size.width.toInt()}x${size.height.toInt()}.png')
              .writeAsBytesSync(bytes!.buffer.asUint8List());
          image.dispose();
        });
      });
    }
  }
  testWidgets('unread filter combines with search and resets on module change',
      (tester) async {
    const module = AndrilModuleConfig.learning;
    final read = ConversationItem(
        id: 'preview-read',
        partner: module.defaultPartner,
        lastMessage: 'Preview read message',
        lastMessageTime: '10:00',
        unreadCount: 0);
    final unread = ConversationItem(
        id: 'preview-unread',
        partner: module.defaultPartner,
        lastMessage: 'Preview unread message',
        lastMessageTime: '10:01',
        unreadCount: 2);
    await tester.pumpWidget(MaterialApp(
        home: ChatListPreviewScope(
            moduleType: module.type,
            status: ChatListPreviewStatus.content,
            conversations: [read, unread],
            child: const AndrilChatsListScreen(moduleConfig: module))));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat_filter_unread')));
    await tester.pumpAndSettle();
    expect(find.text('Preview read message'), findsNothing);
    expect(find.text('Preview unread message'), findsOneWidget);
    await tester.enterText(
        find.byKey(const Key('conversation_search_input')), 'not present');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('empty_search_state')), findsOneWidget);
    await tester.pumpWidget(const MaterialApp(
        home: AndrilChatsListScreen(moduleConfig: AndrilModuleConfig.hobbies)));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<ChoiceChip>(find.byKey(const Key('chat_filter_all')))
            .selected,
        isTrue);
    expect(find.text('Preview unread message'), findsNothing);
  });
  testWidgets(
      'notification action and indicator require explicit preview input',
      (tester) async {
    var opened = 0;
    await tester.pumpWidget(MaterialApp(
        home: AndrilChatsListScreen(
            moduleConfig: AndrilModuleConfig.learning,
            showPreviewBadge: false,
            previewNotificationIndicator: true,
            onNotificationsTap: () => opened++)));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chat_notification_indicator')), findsNothing);
    expect(find.text('MOCK PREVIEW'), findsNothing);
    await tester.tap(find.byKey(const Key('chat_notifications_button')));
    await tester.pumpAndSettle();
    expect(opened, 1);
    await tester.pumpWidget(MaterialApp(
        home: AndrilChatsListScreen(
            moduleConfig: AndrilModuleConfig.learning,
            previewNotificationIndicator: true,
            onNotificationsTap: () => opened++)));
    await tester.pumpAndSettle();
    expect(
        find.byKey(const Key('chat_notification_indicator')), findsOneWidget);
  });
}
