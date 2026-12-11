import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/common/chat/data/realtime/signalr_chat_hub_client.dart';
import 'package:andril_mobile/features/common/chat/presentation/screens/verified_social_text_chat_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../shared_core/authentication/foundation_fakes.dart';

const _ownId = '11111111-1111-4111-8111-111111111111';
const _peerId = '22222222-2222-4222-8222-222222222222';
const _convId = '33333333-3333-4333-8333-333333333333';
const _msg1Id = '44444444-4444-4444-8444-444444444444';
const _msg2Id = '55555555-5555-4555-8555-555555555555';

class _SessionSource extends FakeSessionSource implements BackendSessionSource {
  _SessionSource()
      : super(
          restored: const SessionEvent(
            SessionEventKind.initial,
            subject: 'social-chat-subject',
          ),
        );

  @override
  BackendCredential? get backendCredential => BackendCredential(
        'social-chat-subject',
        'controlled.jwt.token',
        emailConfirmed: true,
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      );

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _FakeHubClient extends SignalRChatHubClient {
  _FakeHubClient()
      : super(
          baseUri: Uri.parse('https://api.example.invalid'),
          accessTokenProvider: () => 'jwt-abc',
          boundModule: 'social',
        );

  final StreamController<SignalRHubEvent> controller =
      StreamController<SignalRHubEvent>.broadcast();
  bool connected = false;
  bool disposed = false;
  String? joinedConversationId;

  @override
  Stream<SignalRHubEvent> get events => controller.stream;

  @override
  bool get isConnected => connected && !disposed;

  @override
  Future<void> connect() async {
    connected = true;
  }

  @override
  Future<void> joinConversation(String module, String conversationId) async {
    joinedConversationId = conversationId;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    connected = false;
    if (!controller.isClosed) {
      await controller.close();
    }
  }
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
      'VerifiedSocialTextChatScreen refreshes on MessageCreated and denies on ConversationAccessRevoked',
      (tester) async {
    final session = SessionController(_SessionSource());
    await session.start();
    session.setModuleAdmission(
      owner: session.backendSession!,
      module: 'social',
      authorized: true,
      setActive: true,
    );

    var fetchCount = 0;
    final api = AndrilApiClient(
      AppConfig.fromValues(
        environment: 'testing',
        supabaseUrl: 'https://synthetic.supabase.co',
        publicKey: 'sb_publishable_synthetic',
        apiBaseUrl: 'https://api.example.invalid',
      ),
      session,
      adapter: _TestAdapter((_) async {
        fetchCount++;
        final list = [
          {
            'messageId': _msg1Id,
            'conversationId': _convId,
            'senderProfileId': _peerId,
            'text': 'First message',
            'createdAtUtc': '2026-12-01T12:00:00Z',
          },
          if (fetchCount >= 2)
            {
              'messageId': _msg2Id,
              'conversationId': _convId,
              'senderProfileId': _peerId,
              'text': 'Live SignalR message',
              'createdAtUtc': '2026-12-01T12:01:00Z',
            },
        ];
        return _jsonResponse(200, list);
      }),
    );

    final hubClient = _FakeHubClient();
    await tester.pumpWidget(
      MaterialApp(
        home: VerifiedSocialTextChatScreen(
          api: api,
          owner: session.backendSession!,
          ownProfileId: _ownId,
          peerProfileId: _peerId,
          conversationId: _convId,
          authorizationChanges: session,
          isAuthorized: () =>
              session.activeModule == 'social' &&
              session.isModuleHomeAuthorized('social'),
          realtimeClientBuilder: () => hubClient,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('First message'), findsOneWidget);
    expect(hubClient.isConnected, isTrue);
    expect(hubClient.joinedConversationId, _convId);

    hubClient.controller.add(
      const SignalRHubEvent(
        target: 'MessageCreated',
        arguments: [
          {'conversationId': _convId}
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Live SignalR message'), findsOneWidget);

    await tester.tap(find.byTooltip('Virtual gifts'));
    await tester.pumpAndSettle();
    hubClient.controller.add(
      const SignalRHubEvent(
        target: 'ConversationAccessRevoked',
        arguments: [
          {'conversationId': _convId}
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Gifts are unavailable for this conversation.'), findsOneWidget);
    Navigator.of(tester.element(find.text('Gifts are unavailable for this conversation.'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('Conversation access unavailable.'), findsOneWidget);
    expect(hubClient.disposed, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    session.dispose();
  });

  testWidgets(
      'VerifiedSocialTextChatScreen keeps HTTP history when realtime client is omitted',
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
      adapter: _TestAdapter((_) async => _jsonResponse(200, [
            {
              'messageId': _msg1Id,
              'conversationId': _convId,
              'senderProfileId': _peerId,
              'text': 'HTTP only message',
              'createdAtUtc': '2026-12-01T12:00:00Z',
            },
          ])),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: VerifiedSocialTextChatScreen(
          api: api,
          owner: session.backendSession!,
          ownProfileId: _ownId,
          peerProfileId: _peerId,
          conversationId: _convId,
          authorizationChanges: session,
          isAuthorized: () =>
              session.activeModule == 'social' &&
              session.isModuleHomeAuthorized('social'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('HTTP only message'), findsOneWidget);

    session.dispose();
  });

  testWidgets(
      'VerifiedSocialTextChatScreen survives SignalR connect failure and keeps HTTP history',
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
      adapter: _TestAdapter((_) async => _jsonResponse(200, [
            {
              'messageId': _msg1Id,
              'conversationId': _convId,
              'senderProfileId': _peerId,
              'text': 'Still on HTTP',
              'createdAtUtc': '2026-12-01T12:00:00Z',
            },
          ])),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: VerifiedSocialTextChatScreen(
          api: api,
          owner: session.backendSession!,
          ownProfileId: _ownId,
          peerProfileId: _peerId,
          conversationId: _convId,
          authorizationChanges: session,
          isAuthorized: () =>
              session.activeModule == 'social' &&
              session.isModuleHomeAuthorized('social'),
          realtimeClientBuilder: () => _FailingHubClient(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Still on HTTP'), findsOneWidget);

    session.dispose();
  });
}

class _FailingHubClient extends SignalRChatHubClient {
  _FailingHubClient()
      : super(
          baseUri: Uri.parse('https://api.example.invalid'),
          accessTokenProvider: () => 'jwt-abc',
          boundModule: 'social',
        );

  @override
  Future<void> connect() => Future<void>.error(StateError('synthetic socket failure'));
}
