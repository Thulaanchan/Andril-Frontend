import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:andril_mobile/app/router/learning_router.dart';
import 'package:andril_mobile/app/router/hobbies_router.dart';
import 'package:andril_mobile/app/router/routes/social/social_routes.dart';
import 'package:andril_mobile/app/dependencies/registrations/social/social_dependencies.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/common/chat/domain/module_config.dart';
import 'package:andril_mobile/features/common/chat/presentation/lifecycle/module_chat_lifecycle.dart';
import 'package:andril_mobile/features/common/chat/presentation/navigation/dating_chat_navigation_adapter.dart';
import 'package:andril_mobile/features/common/notifications/presentation/screens/notifications_unavailable_screen.dart';
import 'package:andril_mobile/features/common/notifications/presentation/screens/notification_inbox_screen.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_bottom_nav_bar.dart';
import 'package:andril_mobile/features/social/home/widgets/social_prototype_navigation.dart';
import 'package:andril_mobile/features/social/likes_matches/domain/authorization/social_access_boundary.dart';
import '../../../shared_core/authentication/foundation_fakes.dart';

class _Policy implements LearningAccessPolicy, HobbiesAccessPolicy {
  @override
  bool get isAuthenticated => true;
  @override
  bool get isLearningActivated => true;
  @override
  bool get isHobbiesActivated => true;
}

void main() {
  testWidgets('Learning Chat bell uses existing guarded notification route',
      (tester) async {
    final router = createLearningRouter(
        accessPolicy: _Policy(), initialLocation: '/learning/chat');
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    await tester.tap(find.byKey(const Key('chat_notifications_button')));
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.last.route.path,
        '/learning/notifications');
    expect(find.byType(NotificationsUnavailableScreen), findsOneWidget);
    expect(find.byType(NotificationInboxScreen), findsNothing);
    await tester.pumpWidget(const SizedBox());
    router.dispose();
  });

  testWidgets('Hobbies Chat reuses Clubs navigation and notification authority',
      (tester) async {
    final source = FakeSessionSource(
        restored: const SessionEvent(SessionEventKind.initial,
            subject: 'preview-owner'));
    final session = SessionController(source);
    await session.start();
    final lifecycle = ModuleChatLifecycle.preview(
        session: session,
        moduleType: AndrilModuleType.hobbies,
        moduleProfileId: 'preview-hobbies-profile',
        isModuleActive: () => true);
    final router = createHobbiesRouter(
        accessPolicy: _Policy(),
        initialLocation: HobbiesRoutes.chat,
        chatPreview: lifecycle);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.byType(HobbiesBottomNavBar), findsOneWidget);
    await tester.tap(find.byKey(const Key('chat_notifications_button')));
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.last.route.path,
        HobbiesRoutes.notifications);
    expect(find.byType(NotificationInboxScreen), findsNothing);
    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(HobbiesNavTab.clubs.key));
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.last.route.path,
        HobbiesRoutes.clubs);
    await tester.pumpWidget(const SizedBox());
    router.dispose();
    lifecycle.dispose();
    session.dispose();
    await source.signals.close();
  });

  testWidgets(
      'Dating Chat bell fails closed without profile and logout rejects stale action',
      (tester) async {
    final source = FakeSessionSource(
        restored: const SessionEvent(SessionEventKind.initial,
            subject: 'preview-owner'));
    final session = SessionController(source);
    await session.start();
    final scope = SocialDependenciesScope(
        sessionController: session,
        isSocialOptedIn: true,
        accessEvidence:
            SocialAccessEvidence.authorized(userId: 'preview-owner'));
    final adapter = DatingChatNavigationAdapter.preview(scope: scope);
    final router = adapter.createPreviewRouter();
    await tester.pumpWidget(MaterialApp(
        initialRoute: SocialRoutes.home,
        onGenerateRoute: router.onGenerateRoute));
    await tester.pumpAndSettle();
    tester
        .widget<SocialPrototypeNavigation>(
            find.byType(SocialPrototypeNavigation))
        .onTap(3);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chat_notifications_button')), findsOneWidget);
    await tester.tap(find.byKey(const Key('chat_notifications_button')));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsUnavailableScreen), findsOneWidget);
    expect(find.byType(NotificationInboxScreen), findsNothing);
    Navigator.of(tester.element(find.byType(NotificationsUnavailableScreen)))
        .pop();
    await tester.pumpAndSettle();
    final stale = tester
        .widget<IconButton>(find.byKey(const Key('chat_notifications_button')))
        .onPressed!;
    session.terminateLocalSession();
    await tester.pumpAndSettle();
    stale();
    await tester.pumpAndSettle();
    expect(find.text('Aira'), findsNothing);
    expect(find.byType(NotificationInboxScreen), findsNothing);
    await tester.pumpWidget(const SizedBox());
    adapter.dispose();
    scope.dispose();
    session.dispose();
    await source.signals.close();
  });
}
