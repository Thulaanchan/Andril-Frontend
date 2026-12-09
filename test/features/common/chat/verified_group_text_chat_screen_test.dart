import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/common/chat/domain/module_config.dart';
import 'package:andril_mobile/features/common/chat/presentation/navigation/group_chat_route_factory.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../shared_core/authentication/foundation_fakes.dart';

const _ownId = '11111111-1111-4111-8111-111111111111';
const _convId = '22222222-2222-4222-8222-222222222222';
const _groupId = '33333333-3333-4333-8333-333333333333';
const _msgId = '44444444-4444-4444-8444-444444444444';

class _SessionSource extends FakeSessionSource implements BackendSessionSource {
  _SessionSource()
      : super(
          restored: const SessionEvent(
            SessionEventKind.initial,
            subject: 'group-chat-subject',
          ),
        );

  @override
  BackendCredential? get backendCredential => BackendCredential(
        'group-chat-subject',
        'controlled.jwt.token',
        emailConfirmed: true,
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      );

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _TestAdapter implements HttpClientAdapter {
  _TestAdapter(this.handler);
  final Future<ResponseBody> Function(RequestOptions) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);
}

ResponseBody _jsonResponse(int statusCode, Object body) =>
    ResponseBody.fromBytes(
      Uint8List.fromList(utf8.encode(jsonEncode(body))),
      statusCode,
      headers: const <String, List<String>>{
        'content-type': ['application/json; charset=utf-8'],
      },
    );

void main() {
  testWidgets(
      'GroupChatRouteFactory.verifiedConversation loads history and fails closed on module switch',
      (tester) async {
    final session = SessionController(_SessionSource());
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
      adapter: _TestAdapter((options) async {
        if (options.uri.path.endsWith('/messages')) {
          return _jsonResponse(200, [
            {
              'messageId': _msgId,
              'conversationId': _convId,
              'senderProfileId': _ownId,
              'text': 'Group welcome',
              'createdAtUtc': '2026-12-01T12:00:00Z',
            },
          ]);
        }
        return _jsonResponse(200, {
          'conversationId': _convId,
          'groupId': _groupId,
          'module': 'hobbies',
        });
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: GroupChatRouteFactory.verifiedConversation(
          api: api,
          owner: session.backendSession!,
          module: AndrilModuleType.hobbies,
          ownProfileId: _ownId,
          conversationId: _convId,
          groupId: _groupId,
          authorizationChanges: session,
          isAuthorized: () =>
              session.activeModule == 'hobbies' &&
              session.isModuleHomeAuthorized('hobbies'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Group welcome'), findsOneWidget);

    session.setModuleAdmission(
      owner: session.backendSession!,
      module: 'learning',
      authorized: true,
      setActive: true,
    );
    await tester.pumpAndSettle();

    expect(find.text('Conversation access unavailable.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    session.dispose();
  });
}
