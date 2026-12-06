import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/common/chat/domain/contracts/chat_contract.dart';
import 'package:andril_mobile/features/common/chat/domain/module_config.dart';
import 'package:andril_mobile/features/common/chat/presentation/dependencies/chat_dependencies.dart';
import 'package:andril_mobile/features/common/chat/presentation/lifecycle/module_chat_lifecycle.dart';
import 'package:andril_mobile/features/common/chat/presentation/screens/http_conversation_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../shared_core/authentication/foundation_fakes.dart';

const _ownId = '11111111-1111-4111-8111-111111111111';
const _convId = '22222222-2222-4222-8222-222222222222';
const _msgId = '33333333-3333-4333-8333-333333333333';

class _SessionSource extends FakeSessionSource implements BackendSessionSource {
  _SessionSource()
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
  testWidgets('HttpConversationScreen fails closed when unconfigured',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: HttpConversationScreen(title: 'Chat'),
      ),
    );
    expect(find.byKey(const ValueKey('chat-unavailable-state')), findsOneWidget);
  });

  testWidgets('HttpConversationScreen loads history via ChatDependencies.httpDevelopment',
      (tester) async {
    final session = SessionController(_SessionSource());
    await session.start();
    session.setModuleAdmission(
      owner: session.backendSession!,
      module: 'social',
      authorized: true,
      setActive: true,
    );
    final lifecycle = ModuleChatLifecycle.preview(
      session: session,
      moduleType: AndrilModuleType.social,
      moduleProfileId: _ownId,
      isModuleActive: () => true,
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
        if (options.uri.path.endsWith('/open')) {
          return _jsonResponse(200, {'status': 1});
        }
        if (options.uri.path.endsWith('/messages')) {
          return _jsonResponse(200, [
            {
              'messageId': _msgId,
              'conversationId': _convId,
              'text': 'Hello from HTTP chat',
              'createdAtUtc': '2026-12-01T12:00:00Z',
            },
          ]);
        }
        return _jsonResponse(200, {});
      }),
    );

    final scope = ChatRequestScope(
      subject: 'chat-subject',
      module: AndrilModuleType.social,
      profileId: _ownId,
      conversationId: _convId,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HttpConversationScreen(
          title: 'Private Chat',
          viewModelBuilder: () => ChatDependencies.httpDevelopment(
            lifecycle: lifecycle,
            scope: scope,
            sessionController: session,
            apiClient: api,
            authorizeAccess: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hello from HTTP chat'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    lifecycle.dispose();
    session.dispose();
  });
}
