import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/app/router/learning_router.dart';
import 'package:andril_mobile/app/router/routes/social/social_router.dart';
import 'package:andril_mobile/app/router/routes/social/social_routes.dart';
import 'package:andril_mobile/app/dependencies/registrations/social/social_dependencies.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/common/notifications/presentation/screens/notifications_unavailable_screen.dart';
import 'package:andril_mobile/features/common/notifications/presentation/screens/notification_inbox_screen.dart';
import 'package:andril_mobile/features/social/likes_matches/domain/authorization/social_access_boundary.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';

import '../../../shared_core/authentication/foundation_fakes.dart';

class _LearningPolicy implements LearningAccessPolicy {
  _LearningPolicy({
    this.isAuthenticated = true,
    this.isLearningActivated = true,
  });

  @override
  final bool isAuthenticated;

  @override
  final bool isLearningActivated;
}

class _SessionSource extends FakeSessionSource implements BackendSessionSource {
  _SessionSource({String subject = 'member'})
      : super(
          restored: SessionEvent(SessionEventKind.initial, subject: subject),
        ) {
    backendCredential = BackendCredential(
      subject,
      'fake.a.token',
      emailConfirmed: true,
    );
  }

  @override
  BackendCredential? backendCredential;

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _RecordingAdapter implements HttpClientAdapter {
  final calls = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    calls.add(options);
    final isNotifications = options.uri.path == '/api/v1/notifications/social';
    final body = isNotifications
        ? jsonEncode([
            {
              'id': 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
              'type': 'message',
              'title': 'Dating profile test notification',
              'preview': null,
              'createdAtUtc': '2026-12-01T10:00:00Z',
              'readAtUtc': null,
              'isRead': false,
            }
          ])
        : options.uri.path == '/api/v1/social/explore'
            ? '[]'
            : '{}';
    return ResponseBody.fromString(body, 200, headers: {
      'content-type': ['application/json'],
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  testWidgets('Learning notification route preserves Learning admission',
      (tester) async {
    for (final policy in [
      _LearningPolicy(isAuthenticated: false, isLearningActivated: false),
      _LearningPolicy(isAuthenticated: true, isLearningActivated: false),
    ]) {
      final router = createLearningRouter(
        accessPolicy: policy,
        initialLocation: '/learning/notifications',
      );
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      expect(
          router.routeInformationProvider.value.uri.path,
          policy.isAuthenticated
              ? '/learning/access-denied'
              : '/learning/welcome');
      expect(find.byType(NotificationInboxScreen), findsNothing);
      expect(find.byType(NotificationsUnavailableScreen), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      router.dispose();
    }
  });

  testWidgets('authorized Social entry opens Dating notifications safely',
      (tester) async {
    final session = SessionController(_SessionSource());
    await session.start();
    final scope = SocialDependenciesScope(
      sessionController: session,
      accessEvidence: SocialAccessEvidence.authorized(userId: 'member'),
    );
    addTearDown(scope.dispose);
    addTearDown(session.dispose);
    final socialRouter = SocialRouter(scope: scope);

    await tester.pumpWidget(MaterialApp(
      onGenerateRoute: socialRouter.onGenerateRoute,
      initialRoute: SocialRoutes.home,
    ));
    await tester.pumpAndSettle();
    final notificationButton = find.byTooltip('Notifications');
    expect(notificationButton, findsOneWidget);
    await tester.tap(notificationButton);
    await tester.pumpAndSettle();

    expect(find.byType(NotificationsUnavailableScreen), findsOneWidget);
    expect(find.text('Dating notifications'), findsOneWidget);
  });

  testWidgets(
      'Dating route resolves canonical profile and uses authenticated social wire scope',
      (tester) async {
    final source = _SessionSource(subject: 'account-subject');
    final session = SessionController(source);
    await session.start();
    session.setModuleAdmission(
      owner: session.backendSession!,
      module: 'social',
      authorized: true,
      setActive: true,
    );
    final adapter = _RecordingAdapter();
    final api = AndrilApiClient(
      AppConfig.fromValues(
        environment: 'development',
        supabaseUrl: 'https://synthetic.supabase.co',
        publicKey: 'sb_publishable_synthetic',
        apiBaseUrl: 'https://api.example.invalid',
      ),
      session,
      adapter: adapter,
    );
    final scope = SocialDependenciesScope(
      sessionController: session,
      accessEvidence:
          SocialAccessEvidence.authorized(userId: 'account-subject'),
      apiClient: api,
    );
    addTearDown(() {
      scope.dispose();
      api.close();
      session.dispose();
      source.signals.close();
    });
    final router = SocialRouter(
      scope: scope,
      datingProfileId: () => 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
    );
    expect(scope.isSocialAuthorized, isTrue);
    expect(session.backendSession, isNotNull);
    expect(scope.notificationApiClient, isNotNull);
    expect(
        router.datingProfileId?.call(), 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa');

    await tester.pumpWidget(MaterialApp(
      onGenerateRoute: router.onGenerateRoute,
      initialRoute: SocialRoutes.home,
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();

    expect(find.byType(NotificationInboxScreen), findsOneWidget);
    expect(
      tester
          .widget<NotificationInboxScreen>(find.byType(NotificationInboxScreen))
          .viewModel
          .context,
      isNotNull,
    );
    final inbox = tester.widget<NotificationInboxScreen>(
      find.byType(NotificationInboxScreen),
    );
    expect(inbox.viewModel.context!.session, session.backendSession);
    final notificationCalls = adapter.calls
        .where((call) => call.uri.path == '/api/v1/notifications/social')
        .toList();
    expect(notificationCalls, hasLength(2));
    expect(notificationCalls.map((call) => call.uri.queryParameters['maxItems']),
        ['100', '20']);
    for (final call in notificationCalls) {
      expect(call.headers['Authorization'], startsWith('Bearer '));
    }
    expect(find.text('account-subject'), findsNothing);
    expect(find.text('Dating profile test notification'), findsOneWidget);
  });
}
