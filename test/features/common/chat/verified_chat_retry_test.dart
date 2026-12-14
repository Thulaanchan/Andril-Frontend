import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/common/chat/domain/module_config.dart';
import 'package:andril_mobile/features/common/chat/presentation/screens/verified_social_text_chat_screen.dart';
import 'package:andril_mobile/features/common/chat/presentation/screens/verified_group_text_chat_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../../shared_core/authentication/foundation_fakes.dart';

const own = '11111111-1111-4111-8111-111111111111';
const peer = '22222222-2222-4222-8222-222222222222';
const conversation = '33333333-3333-4333-8333-333333333333';

class Source extends FakeSessionSource implements BackendSessionSource {
  Source()
    : super(
        restored: const SessionEvent(
          SessionEventKind.initial,
          subject: 'retry-subject',
        ),
      );
  @override
  BackendCredential? get backendCredential => BackendCredential(
    'retry-subject',
    'controlled.jwt.token',
    emailConfirmed: true,
    expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
  );
  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class Adapter implements HttpClientAdapter {
  Adapter(this.handler);
  final Future<ResponseBody> Function(RequestOptions) handler;
  @override
  void close({bool force = false}) {}
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) => handler(o);
}

ResponseBody response(int status, Object body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    'content-type': ['application/json'],
  },
);

void main() {
  for (final group in [false, true]) {
    testWidgets(
      '${group ? 'group' : 'private'} loads older canonical messages and invalidates replaced scope',
      (t) async {
        final session = SessionController(Source());
        await session.start();
        session.setModuleAdmission(
          owner: session.backendSession!,
          module: 'social',
          authorized: true,
          setActive: true,
        );
        final signal = ValueNotifier(true);
        var pages = 0;
        Map<String, Object?> message(bool older) => {
          'messageId': older
              ? '44444444-4444-4444-8444-444444444444'
              : '55555555-5555-4555-8555-555555555555',
          'conversationId': conversation,
          'senderProfileId': own,
          'text': older
              ? 'Older canonical message'
              : 'Recent canonical message',
          'createdAtUtc': older
              ? '2026-12-08T08:00:00Z'
              : '2026-12-09T08:00:00Z',
        };
        final api = AndrilApiClient(
          AppConfig.fromValues(
            environment: 'testing',
            supabaseUrl: 'https://synthetic.supabase.co',
            publicKey: 'sb_publishable_synthetic',
            apiBaseUrl: 'https://api.example.invalid',
          ),
          session,
          adapter: Adapter((o) async {
            if (o.uri.path.endsWith('/incoming')) return response(200, {});
            if (o.method == 'POST')
              return response(200, {
                'module': 'social',
                'groupId': conversation,
                'conversationId': conversation,
              });
            pages++;
            if (pages == 1) return response(200, [message(false)]);
            expect(o.uri.queryParameters['beforeUtc'], isNotNull);
            return response(200, pages == 2 ? [message(true)] : []);
          }),
        );
        Widget screen(String id) => MaterialApp(
          home: group
              ? VerifiedGroupTextChatScreen(
                  api: api,
                  owner: session.backendSession!,
                  module: AndrilModuleType.social,
                  ownProfileId: own,
                  conversationId: id,
                  groupId: id,
                  authorizationChanges: signal,
                  isAuthorized: () => signal.value,
                )
              : VerifiedSocialTextChatScreen(
                  api: api,
                  owner: session.backendSession!,
                  ownProfileId: own,
                  peerProfileId: peer,
                  conversationId: id,
                  authorizationChanges: signal,
                  isAuthorized: () => signal.value,
                ),
        );
        await t.pumpWidget(screen(conversation));
        await t.pumpAndSettle();
        await t.tap(find.text('Load older messages'));
        await t.pumpAndSettle();
        expect(find.text('Recent canonical message'), findsOneWidget);
        expect(find.text('Older canonical message'), findsOneWidget);
        await t.tap(find.text('Load older messages'));
        await t.pumpAndSettle();
        expect(
          t
              .widget<TextButton>(
                find.widgetWithText(TextButton, 'Load older messages'),
              )
              .onPressed,
          isNull,
        );
        expect(pages, 3);
        await t.pumpWidget(screen('66666666-6666-4666-8666-666666666666'));
        await t.pumpAndSettle();
        expect(find.text('Older canonical message'), findsNothing);
        expect(find.byType(TextField), findsNothing);
        await t.pumpWidget(const SizedBox.shrink());
        api.close();
        session.dispose();
        signal.dispose();
      },
    );
  }
  for (final group in [false, true]) {
    for (final reconcile in [false, true]) {
      testWidgets(
        '${group ? 'group' : 'private'} uncertain send ${reconcile ? 'reconciles history' : 'retries same identity'}',
        (t) async {
          final session = SessionController(Source());
          await session.start();
          session.setModuleAdmission(
            owner: session.backendSession!,
            module: 'social',
            authorized: true,
            setActive: true,
          );
          final access = ValueNotifier(true);
          final writes = <Map<String, dynamic>>[];
          final api = AndrilApiClient(
            AppConfig.fromValues(
              environment: 'testing',
              supabaseUrl: 'https://synthetic.supabase.co',
              publicKey: 'sb_publishable_synthetic',
              apiBaseUrl: 'https://api.example.invalid',
            ),
            session,
            adapter: Adapter((o) async {
              if (o.uri.path.endsWith('/incoming'))
                return response(200, {'items': [], 'nextCursor': null});
              if (o.uri.path.endsWith('/conversations/group'))
                return response(200, {
                  'module': 'social',
                  'groupId': conversation,
                  'conversationId': conversation,
                });
              if (o.method == 'POST') {
                writes.add(
                  jsonDecode(o.data as String) as Map<String, dynamic>,
                );
                if (writes.length == 1) return response(503, {});
                return response(201, {
                  'messageId': writes.last['messageId'],
                  'conversationId': conversation,
                  'module': 'social',
                  'text': writes.last['text'],
                  'moodTone': null,
                  'createdAtUtc': '2026-12-09T08:00:00Z',
                });
              }
              return response(
                200,
                reconcile && writes.isNotEmpty
                    ? [
                        {
                          'messageId': writes.first['messageId'],
                          'conversationId': conversation,
                          'senderProfileId': own,
                          'text': writes.first['text'],
                          'createdAtUtc': '2026-12-09T08:00:00Z',
                        },
                      ]
                    : [],
              );
            }),
          );
          Widget screen() => MaterialApp(
            home: group
                ? VerifiedGroupTextChatScreen(
                    api: api,
                    owner: session.backendSession!,
                    module: AndrilModuleType.social,
                    ownProfileId: own,
                    conversationId: conversation,
                    groupId: conversation,
                    authorizationChanges: access,
                    isAuthorized: () => access.value,
                  )
                : VerifiedSocialTextChatScreen(
                    api: api,
                    owner: session.backendSession!,
                    ownProfileId: own,
                    peerProfileId: peer,
                    conversationId: conversation,
                    authorizationChanges: access,
                    isAuthorized: () => access.value,
                  ),
          );
          await t.pumpWidget(screen());
          await t.pumpAndSettle();
          await t.enterText(find.byType(TextField), 'Keep this message');
          await t.tap(find.byTooltip('Send message'));
          await t.pumpAndSettle();
          expect(writes, hasLength(1));
          expect(
            t.widget<TextField>(find.byType(TextField)).controller!.text,
            'Keep this message',
          );
          await t.tap(find.byTooltip('Refresh recent messages'));
          await t.pumpAndSettle();
          if (reconcile) {
            expect(writes, hasLength(1));
            expect(
              t.widget<TextField>(find.byType(TextField)).controller!.text,
              isEmpty,
            );
            expect(find.text('Keep this message'), findsOneWidget);
          } else {
            await t.tap(find.byTooltip('Retry message'));
            await t.pumpAndSettle();
            expect(writes, hasLength(2));
            expect(writes[1], writes[0]);
          }
          access.value = false;
          await t.pumpAndSettle();
          expect(find.byType(TextField), findsNothing);
          await t.pumpWidget(const SizedBox.shrink());
          api.close();
          session.dispose();
          access.dispose();
        },
      );
    }
  }
}
