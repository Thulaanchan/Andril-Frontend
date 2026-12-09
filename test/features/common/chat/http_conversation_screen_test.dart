import 'dart:async';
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
  _sendStateTests();
  testWidgets('HttpConversationScreen fails closed when unconfigured',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: HttpConversationScreen(title: 'Chat'),
      ),
    );
    expect(
        find.byKey(const ValueKey('chat-unavailable-state')), findsOneWidget);
  });

  testWidgets(
      'HttpConversationScreen loads history via ChatDependencies.httpDevelopment',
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

class _Harness {
  _Harness(this.session, this.lifecycle, this.api);
  final SessionController session;
  final ModuleChatLifecycle lifecycle;
  final AndrilApiClient api;
  static Future<_Harness> create(
      Future<ResponseBody> Function(RequestOptions) handler) async {
    final session = SessionController(_SessionSource());
    await session.start();
    session.setModuleAdmission(
        owner: session.backendSession!,
        module: 'social',
        authorized: true,
        setActive: true);
    final lifecycle = ModuleChatLifecycle.preview(
        session: session,
        moduleType: AndrilModuleType.social,
        moduleProfileId: _ownId,
        isModuleActive: () => true);
    final api = AndrilApiClient(
        AppConfig.fromValues(
            environment: 'testing',
            supabaseUrl: 'https://synthetic.supabase.co',
            publicKey: 'sb_publishable_synthetic',
            apiBaseUrl: 'https://api.example.invalid'),
        session,
        adapter: _TestAdapter(handler));
    return _Harness(session, lifecycle, api);
  }

  Widget screen() => MaterialApp(
      home: HttpConversationScreen(
          title: 'Private Chat',
          viewModelBuilder: () => ChatDependencies.httpDevelopment(
              lifecycle: lifecycle,
              scope: ChatRequestScope(
                  subject: 'chat-subject',
                  module: AndrilModuleType.social,
                  profileId: _ownId,
                  conversationId: _convId),
              sessionController: session,
              apiClient: api,
              authorizeAccess: () {})));
  void dispose() {
    lifecycle.dispose();
    api.close();
    session.dispose();
  }
}

void _sendStateTests() {
  for (final size in [
    const Size(320, 600),
    const Size(390, 844),
    const Size(430, 932)
  ]) {
    testWidgets('pending send prevents duplicates and reconciles at $size',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final pending = Completer<ResponseBody>();
      var posts = 0;
      Map<String, Object?>? message;
      final h = await _Harness.create((options) async {
        if (options.method == 'POST') {
          posts++;
          final data = jsonDecode(options.data as String) as Map;
          message = {
            'messageId': data['messageId'],
            'conversationId': _convId,
            'module': 'social',
            'text': data['text'],
            'createdAtUtc': '2026-12-01T12:00:00Z'
          };
          return pending.future;
        }
        return _jsonResponse(200, message == null ? [] : [message]);
      });
      await tester.pumpWidget(h.screen());
      await tester.pumpAndSettle();
      await tester.enterText(
          find.byKey(const ValueKey('chat-composer-input')), 'My draft');
      await tester.tap(find.byKey(const ValueKey('chat-send-button')));
      await tester.pumpAndSettle();
      expect(posts, 1);
      expect(
          tester
              .widget<IconButton>(
                  find.byKey(const ValueKey('chat-send-button')))
              .onPressed,
          isNull);
      expect(find.text('Sending…'), findsOneWidget);
      expect(find.text('My draft'), findsOneWidget);
      pending.complete(_jsonResponse(201, message!));
      await tester.pumpAndSettle();
      expect(find.text('My draft'), findsOneWidget);
      expect(find.text('Sending…'), findsNothing);
      expect(posts, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      h.dispose();
    });
  }

  testWidgets(
      'failed send retains exact draft and reuses request identity on explicit retry',
      (tester) async {
    final requests = <Map>[];
    final h = await _Harness.create((options) async {
      if (options.method == 'POST') {
        requests.add(Map.of(jsonDecode(options.data as String) as Map));
        return _jsonResponse(409, {});
      }
      return _jsonResponse(200, []);
    });
    await tester.pumpWidget(h.screen());
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const ValueKey('chat-composer-input')), 'Retain this draft');
    await tester.tap(find.byKey(const ValueKey('chat-send-button')));
    await tester.pumpAndSettle();
    expect(find.text('Retain this draft'), findsOneWidget);
    expect(find.text('Message could not be sent.'), findsOneWidget);
    await tester.tap(find.text('Retry send'));
    await tester.pumpAndSettle();
    expect(requests.length, 2);
    expect(requests[1], requests[0]);
    await tester.pumpWidget(const SizedBox.shrink());
    h.dispose();
  });

  testWidgets('revoked scope clears draft and disables composer and send',
      (tester) async {
    final h = await _Harness.create((_) async => _jsonResponse(200, []));
    await tester.pumpWidget(h.screen());
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('chat-composer-input')),
        'Private unsent draft');
    h.lifecycle.invalidate();
    await tester.pumpAndSettle();
    expect(find.text('Private unsent draft'), findsNothing);
    expect(
        find.byKey(const ValueKey('chat-access-denied-state')), findsOneWidget);
    expect(
        tester
            .widget<TextField>(
                find.byKey(const ValueKey('chat-composer-input')))
            .enabled,
        isFalse);
    expect(
        tester
            .widget<IconButton>(find.byKey(const ValueKey('chat-send-button')))
            .onPressed,
        isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    h.dispose();
  });

  testWidgets('history failure disables sending until successful retry',
      (tester) async {
    var fails = true;
    final h = await _Harness.create(
        (_) async => _jsonResponse(fails ? 503 : 200, fails ? {} : []));
    await tester.pumpWidget(h.screen());
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<IconButton>(find.byKey(const ValueKey('chat-send-button')))
            .onPressed,
        isNull);
    fails = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('No messages yet.'), findsOneWidget);
    expect(
        tester
            .widget<IconButton>(find.byKey(const ValueKey('chat-send-button')))
            .onPressed,
        isNotNull);
    await tester.pumpWidget(const SizedBox.shrink());
    h.dispose();
  });
}
