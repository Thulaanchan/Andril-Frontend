import 'dart:typed_data';
import 'package:andril_mobile/features/common/notifications/presentation/viewmodels/notifications_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:andril_mobile/app/router/learning_router.dart';
import 'package:andril_mobile/app/router/hobbies_router.dart';
import 'package:andril_mobile/app/router/routes/social/social_router.dart';
import 'package:andril_mobile/app/dependencies/registrations/social/social_dependencies.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/common/chat/domain/module_config.dart';
import 'package:andril_mobile/features/common/chat/domain/group_chat_models.dart';
import 'package:andril_mobile/features/common/chat/presentation/navigation/group_chat_navigation.dart';
import 'package:andril_mobile/features/common/chat/presentation/navigation/group_chat_route_factory.dart';
import 'package:andril_mobile/features/common/chat/presentation/screens/group_chat_screens.dart';
import 'package:andril_mobile/features/common/chat/presentation/screens/andril_chats_list_screen.dart';
import 'package:andril_mobile/features/common/chat/presentation/widgets/chat_surface_widgets.dart';
import 'package:andril_mobile/features/common/notifications/presentation/screens/notifications_route_factory.dart';
import 'package:andril_mobile/features/common/notifications/presentation/screens/notification_inbox_screen.dart';
import 'package:andril_mobile/features/common/notifications/domain/notification_request_context.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_bottom_nav_bar.dart';
import 'package:andril_mobile/features/social/home/widgets/social_prototype_navigation.dart';
import '../../../shared_core/authentication/foundation_fakes.dart';
import 'group_chat_visual_test.dart' show reviewGroup;

class _Source extends FakeSessionSource implements BackendSessionSource {
  _Source()
      : super(
            restored: const SessionEvent(SessionEventKind.initial,
                subject: 'fixture-account'));
  @override
  BackendCredential? backendCredential = const BackendCredential(
      'fixture-account', 'test.credential.only',
      emailConfirmed: true);
  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _Adapter implements HttpClientAdapter {
  final calls = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? stream,
      Future<void>? cancel) async {
    calls.add(options);
    return ResponseBody.fromString('{}', 403, headers: {
      Headers.contentTypeHeader: ['application/json']
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  for (final module in AndrilModuleConfig.values) {
    testWidgets(
        '${module.name} header and all five canonical tabs including Chat',
        (tester) async {
      final selected = <int>[];
      final group = reviewGroup(module);
      await tester.pumpWidget(MaterialApp(
          home: Builder(
              builder: (context) => GroupChatsScreen(
                  moduleConfig: module,
                  state: GroupChatSurfaceState.content,
                  previewMode: true,
                  previewMembershipAuthorized: true,
                  groups: [group],
                  onDestinationSelected: (index) {
                    selected.add(index);
                    if (index == 3)
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  AndrilChatsListScreen(moduleConfig: module)));
                  }))));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('group_entry_heading')), findsOneWidget);
      expect(
          tester
              .widget<Text>(find.byKey(const Key('group_entry_heading')))
              .data,
          ['Classroom', 'Club', 'Zones'][module.type.index]);
      expect(find.byType(AndrilChatLogo), findsOneWidget);
      expect(find.text('MOCK PREVIEW'), findsNothing);
      final image = tester.widget<Image>(find.descendant(
          of: find.byType(AndrilChatLogo), matching: find.byType(Image)));
      expect((image.image as AssetImage).assetName,
          'assets/branding/andril_black_logo.png');
      expect(
          find.descendant(
              of: find.byType(AndrilChatLogo),
              matching: find.byType(ColorFiltered)),
          findsOneWidget);
      final bell = tester.widget<IconButton>(
          find.byKey(const Key('group_notifications_button')));
      expect(bell.style!.backgroundColor!.resolve({}), Colors.transparent);
      switch (module.type) {
        case AndrilModuleType.learning:
          expect(
              tester
                  .widget<NavigationBar>(find.byType(NavigationBar))
                  .selectedIndex,
              1);
        case AndrilModuleType.hobbies:
          expect(
              tester
                  .widget<HobbiesBottomNavBar>(find.byType(HobbiesBottomNavBar))
                  .currentTab,
              HobbiesNavTab.clubs);
        case AndrilModuleType.social:
          expect(
              tester
                  .widget<SocialPrototypeNavigation>(
                      find.byType(SocialPrototypeNavigation))
                  .currentIndex,
              1);
      }
      final labels = [
        'Home',
        switch (module.type) {
          AndrilModuleType.learning => 'Classroom',
          AndrilModuleType.hobbies => 'Clubs',
          AndrilModuleType.social => 'Zones'
        },
        'Explore',
        'Chat',
        'Profile'
      ];
      for (final index in [0, 1, 2, 4, 3]) {
        await tester.tap(find
            .descendant(
                of: find.byType(GroupChatNavigation),
                matching: find.text(labels[index]))
            .last);
        await tester.pumpAndSettle();
        expect(selected.last, index);
      }
      expect(find.byType(AndrilChatsListScreen), findsOneWidget);
      expect(
          tester
              .widget<AndrilChatsListScreen>(find.byType(AndrilChatsListScreen))
              .moduleConfig
              .type,
          module.type);
      Navigator.pop(tester.element(find.byType(AndrilChatsListScreen)));
      await tester.pumpAndSettle();
      expect(find.text(group.name), findsOneWidget);
    });
    testWidgets(
        '${module.name} factory bell uses existing scoped inbox and returns to group list',
        (tester) async {
      final source = _Source();
      final session = SessionController(source);
      await session.start();
      final adapter = _Adapter();
      final api = AndrilApiClient(
          AppConfig.fromValues(
              environment: 'development',
              supabaseUrl: 'https://fixture.supabase.co',
              publicKey: 'sb_publishable_fixture',
              apiBaseUrl: 'https://api.example.invalid'),
          session,
          adapter: adapter);
      final factory = NotificationsRouteFactory(
          sessionController: session,
          apiClient: api,
          moduleProfileId: (m) =>
              m == NotificationModule.values[module.type.index]
                  ? 'fixture-${module.type.name}-profile'
                  : null);
      await tester.pumpWidget(MaterialApp(
          home: GroupChatRouteFactory.productionList(module,
              notifications: factory)));
      await tester.pumpAndSettle();
      final capturedBell = tester
          .widget<IconButton>(
              find.byKey(const Key('group_notifications_button')))
          .onPressed!;
      await tester.tap(find.byKey(const Key('group_notifications_button')));
      await tester.pumpAndSettle();
      capturedBell();
      await tester.pumpAndSettle();
      expect(
          tester
              .widget<NotificationInboxScreen>(
                  find.byType(NotificationInboxScreen))
              .module,
          NotificationModule.values[module.type.index]);
      expect(adapter.calls.single.uri.path,
          '/api/v1/notifications/${module.type.name}');
      expect(
          tester
              .widget<NotificationInboxScreen>(
                  find.byType(NotificationInboxScreen))
              .viewModel
              .state,
          isA<NotificationsDenied>());
      expect(adapter.calls.single.uri.queryParameters['maxItems'], '20');
      Navigator.pop(tester.element(find.byType(NotificationInboxScreen)));
      await tester.pumpAndSettle();
      expect(find.byType(GroupChatsScreen), findsOneWidget);
      expect(find.byType(NotificationInboxScreen), findsNothing);
      await tester.pumpWidget(const SizedBox());
      api.close();
      session.dispose();
      await source.signals.close();
    });
    testWidgets('${module.name} existing destinations keep production guards',
        (tester) async {
      for (final index in [0, 1, 2, 3, 4]) {
        final path = GroupChatNavigation.destination(module.type, index);
        if (path == null) {
          expect(module.type, AndrilModuleType.social);
          expect(index, 3);
          continue;
        }
        expect(path.startsWith('/${module.type.name}/'), isTrue);
        if (module.type == AndrilModuleType.social) {
          final scope = SocialDependenciesScope();
          final router = SocialRouter(scope: scope);
          await tester.pumpWidget(MaterialApp(
              initialRoute: path, onGenerateRoute: router.onGenerateRoute));
          await tester.pumpAndSettle();
          expect(find.byType(GroupConversationScreen), findsNothing);
          expect(find.byType(AndrilChatsListScreen), findsNothing);
          await tester.pumpWidget(const SizedBox());
          scope.dispose();
        } else {
          final router = module.type == AndrilModuleType.learning
              ? createLearningRouter(initialLocation: path)
              : createHobbiesRouter(initialLocation: path);
          await tester.pumpWidget(MaterialApp.router(routerConfig: router));
          await tester.pumpAndSettle();
          expect(router.routerDelegate.currentConfiguration.uri.path,
              '/${module.type.name}/welcome');
          expect(find.byType(AndrilChatsListScreen), findsNothing);
          await tester.pumpWidget(const SizedBox());
          router.dispose();
        }
      }
    });
  }
  testWidgets('mismatched router module cannot navigate across identities',
      (tester) async {
    final router = createHobbiesRouter();
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(Scaffold).first);
    GroupChatNavigation.openExisting(context, AndrilModuleType.learning, 3);
    await tester.pumpAndSettle();
    expect(
        find.byKey(const Key('group_navigation_unavailable')), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.uri.path,
        '/hobbies/welcome');
    expect(find.byType(AndrilChatsListScreen), findsNothing);
    await tester.pumpWidget(const SizedBox());
    router.dispose();
  });
}
