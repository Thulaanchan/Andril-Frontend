import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/app/dependencies/registrations/learning/learning_dependencies.dart';
import 'package:andril_mobile/app/router/hobbies_router.dart';
import 'package:andril_mobile/app/router/learning_router.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/common/chat/presentation/screens/verified_group_text_chat_screen.dart';
import 'package:andril_mobile/shared_core/account/data/account_repository.dart';
import 'package:andril_mobile/shared_core/account/data/learning_profile_binding.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../shared_core/authentication/foundation_fakes.dart';

const _convId = '11111111-1111-4111-8111-111111111111';
const _profileId = '22222222-2222-4222-8222-222222222222';
const _accountId = '33333333-3333-4333-8333-333333333333';

class _ChatSessionSource extends FakeSessionSource
    implements BackendSessionSource {
  _ChatSessionSource()
      : super(
          restored: const SessionEvent(
            SessionEventKind.initial,
            subject: 'chat-subject',
          ),
        );

  @override
  BackendCredential? get backendCredential => BackendCredential(
        'chat-subject',
        'controlled.jwt.token',
        emailConfirmed: true,
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      );

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _EmptyChatAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async =>
      ResponseBody.fromBytes(
        Uint8List.fromList(utf8.encode(jsonEncode({'messages': []}))),
        200,
        headers: const {
          'content-type': ['application/json; charset=utf-8'],
        },
      );

  @override
  void close({bool force = false}) {}
}

class _LearningAuthPolicy implements LearningAccessPolicy {
  const _LearningAuthPolicy();
  @override
  bool get isAuthenticated => true;
  @override
  bool get isLearningActivated => true;
}

class _HobbiesAuthPolicy implements HobbiesAccessPolicy {
  const _HobbiesAuthPolicy();
  @override
  bool get isAuthenticated => true;
  @override
  bool get isHobbiesActivated => true;
}

void main() {
  testWidgets(
      'createLearningRouter opens VerifiedGroupTextChatScreen for UUID /learning/chat/:id',
      (tester) async {
    final session = SessionController(_ChatSessionSource());
    await session.start();
    session.setModuleAdmission(
      owner: session.backendSession!,
      module: 'learning',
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
      adapter: _EmptyChatAdapter(),
    );
    final binding = LearningProfileBinding.fromJson(
      const {
        'module': 'learning',
        'profileId': _profileId,
        'createdAtUtc': '2026-12-06T00:00:00Z',
      },
      owner: session.backendSession!,
      account: Account.fromJson(const {
        'accountId': _accountId,
        'createdAtUtc': '2026-12-06T00:00:00Z',
        'updatedAtUtc': '2026-12-06T00:00:00Z',
      }),
    );
    final deps = LearningDependenciesScope(
      sessionController: session,
      apiClient: api,
      learningProfileBinding: binding,
    );
    final router = createLearningRouter(
      dependencies: deps,
      accessPolicy: const _LearningAuthPolicy(),
      initialLocation: '/learning/chat/$_convId',
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(VerifiedGroupTextChatScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    router.dispose();
    deps.dispose();
    session.dispose();
  });

  testWidgets(
      'createHobbiesRouter opens VerifiedGroupTextChatScreen for UUID /hobbies/chat/:id',
      (tester) async {
    final session = SessionController(_ChatSessionSource());
    await session.start();
    session.setModuleAdmission(
      owner: session.backendSession!,
      module: 'hobbies',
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
      adapter: _EmptyChatAdapter(),
    );
    final router = createHobbiesRouter(
      accessPolicy: const _HobbiesAuthPolicy(),
      currentHobbiesUserIdResolver: () => _profileId,
      notificationSessionController: session,
      notificationApiClient: api,
      initialLocation: '${HobbiesRoutes.chat}/$_convId',
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(VerifiedGroupTextChatScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    router.dispose();
    session.dispose();
  });
}
