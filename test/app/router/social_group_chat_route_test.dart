import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/app/dependencies/registrations/social/social_dependencies.dart';
import 'package:andril_mobile/app/router/routes/social/social_router.dart';
import 'package:andril_mobile/app/router/routes/social/social_routes.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/common/chat/presentation/screens/verified_group_text_chat_screen.dart';
import 'package:andril_mobile/features/social/likes_matches/domain/authorization/social_access_boundary.dart';
import 'package:andril_mobile/features/social/zones/group_contracts/social_zone.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../shared_core/authentication/foundation_fakes.dart';

const _ownId = '11111111-1111-4111-8111-111111111111';
const _zoneId = '22222222-2222-4222-8222-222222222222';

class _SessionSource extends FakeSessionSource implements BackendSessionSource {
  _SessionSource()
      : super(
          restored: const SessionEvent(
            SessionEventKind.initial,
            subject: 'social-group-subject',
          ),
        );

  @override
  BackendCredential? get backendCredential => BackendCredential(
        'social-group-subject',
        'controlled.jwt.token',
        emailConfirmed: true,
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      );

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _TestAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.uri.path.endsWith('/messages')) {
      return ResponseBody.fromBytes(
        Uint8List.fromList(utf8.encode(jsonEncode(const []))),
        200,
        headers: const <String, List<String>>{
          'content-type': ['application/json; charset=utf-8'],
        },
      );
    }
    return ResponseBody.fromBytes(
      Uint8List.fromList(utf8.encode(jsonEncode({
        'conversationId': _zoneId,
        'groupId': _zoneId,
        'module': 'social',
      }))),
      200,
      headers: const <String, List<String>>{
        'content-type': ['application/json; charset=utf-8'],
      },
    );
  }
}

void main() {
  testWidgets(
      'SocialRouter.groupMessages wires GroupChatRouteFactory.verifiedConversation when authorized',
      (tester) async {
    final session = SessionController(_SessionSource());
    await session.start();
    session.setModuleAdmission(
      owner: session.backendSession!,
      module: 'social',
      authorized: true,
      setActive: true,
    );

    final api = AndrilApiClient(
      AppConfig.fromValues(
        environment: 'testing',
        supabaseUrl: 'https://synthetic.supabase.co',
        publicKey: 'sb_publishable_synthetic',
        apiBaseUrl: 'https://api.example.invalid',
      ),
      session,
      adapter: _TestAdapter(),
    );

    final scope = SocialDependenciesScope(
      accessEvidence: SocialAccessEvidence(
        userId: 'social-group-subject',
        isAdult: true,
        isOptedIn: true,
        isModuleGranted: true,
        verifiedAt: DateTime.now().toUtc(),
        isAuthoritative: true,
      ),
      sessionController: session,
      apiClient: api,
    );
    addTearDown(scope.dispose);

    final router = SocialRouter(
      scope: scope,
      datingProfileId: () => _ownId,
    );

    final route = router.onGenerateRoute(
      const RouteSettings(
        name: SocialRoutes.groupMessages,
        arguments: SocialZone(
          id: _zoneId,
          name: 'Verified Zone',
          description: 'Test zone',
          category: 'Community',
          memberCount: 2,
          membershipStatus: ZoneMembershipStatus.member,
        ),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        onGenerateRoute: (_) => route,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(VerifiedGroupTextChatScreen), findsOneWidget);
    expect(find.text('Verified Zone'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    session.dispose();
  });
}
