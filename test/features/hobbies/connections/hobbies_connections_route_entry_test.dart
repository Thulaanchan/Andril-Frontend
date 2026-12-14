import 'dart:convert';
import 'package:andril_mobile/shared_core/settings/screens/coin_wallet_screen.dart';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/common/chat/presentation/screens/verified_social_text_chat_screen.dart';
import 'package:andril_mobile/features/hobbies/connections/data/repositories/http_hobbies_community_repository.dart';
import 'package:andril_mobile/features/hobbies/connections/presentation/widgets/hobbies_connections_route_entry.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_bottom_nav_bar.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../shared_core/authentication/foundation_fakes.dart';

const _connId = '11111111-1111-4111-8111-111111111111';
const _peerId = '22222222-2222-4222-8222-222222222222';

class _SessionSource extends FakeSessionSource implements BackendSessionSource {
  _SessionSource()
    : super(
        restored: const SessionEvent(
          SessionEventKind.initial,
          subject: 'hobbies-conn-subject',
        ),
      );

  @override
  BackendCredential? get backendCredential => BackendCredential(
    'hobbies-conn-subject',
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
  ) => handler(options);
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
  testWidgets('uses the accepted connection ID for Hobbies Chat and retry', (
    tester,
  ) async {
    final session = SessionController(_SessionSource());
    await session.start();
    session.setModuleAdmission(
      owner: session.backendSession!,
      module: 'hobbies',
      authorized: true,
      setActive: true,
    );
    final chatRequests = <Map<String, Object?>>[];
    final api = AndrilApiClient(
      AppConfig.fromValues(
        environment: 'testing',
        supabaseUrl: 'https://synthetic.supabase.co',
        publicKey: 'sb_publishable_synthetic',
        apiBaseUrl: 'https://api.example.invalid',
      ),
      session,
      adapter: _TestAdapter((request) async {
        if (request.uri.path == '/api/v1/hobbies/connections') {
          return _jsonResponse(200, {
            'connections': [
              {
                'id': _connId,
                'peerProfileId': _peerId,
                'isRequester': true,
                'status': 2,
                'revision': 1,
                'updatedAtUtc': '2026-12-01T12:00:00Z',
              },
            ],
          });
        }
        if (request.method == 'POST' &&
            request.uri.path == '/api/v1/communication/chat/conversations') {
          final payload = request.data is String
              ? jsonDecode(request.data as String)
              : request.data;
          chatRequests.add(payload as Map<String, Object?>);
          if (chatRequests.length == 1 ||
              payload['conversationId'] != _connId ||
              payload['peerProfileId'] != _peerId) {
            return _jsonResponse(403, {'status': 403});
          }
          return _jsonResponse(200, {
            'module': 'hobbies',
            'conversationId': _connId,
          });
        }
        return _jsonResponse(403, {'status': 403});
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HobbiesConnectionsRouteEntry(
          repositoryBuilder: () => HttpHobbiesCommunityRepository(
            sessionController: session,
            apiClient: api,
          ),
          apiClient: api,
          sessionController: session,
          moduleProfileId: () => '33333333-3333-4333-8333-333333333333',
          onBackTap: () {},
          onTabSelected: (_) {},
          availableNavTabs: const {HobbiesNavTab.home},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('hobbies_connections_list')), findsOneWidget);
    const expected = {
      'module': 'hobbies',
      'conversationId': _connId,
      'peerProfileId': _peerId,
    };
    final chatButton = find.byKey(
      const Key('hobbies_connection_chat_btn_${_connId}'),
    );
    await tester.tap(chatButton);
    await tester.pumpAndSettle();
    expect(chatRequests, [expected]);
    expect(
      find.text('Hobbies conversation access is unavailable.'),
      findsOneWidget,
    );
    expect(find.byType(VerifiedSocialTextChatScreen), findsNothing);

    await tester.tap(chatButton);
    await tester.pumpAndSettle();
    expect(chatRequests, [expected, expected]);
    final chat = tester.widget<VerifiedSocialTextChatScreen>(
      find.byType(VerifiedSocialTextChatScreen),
    );
    expect(chat.conversationId, _connId);
    expect(chat.peerProfileId, _peerId);
    expect(chat.realtimeClientBuilder, isNotNull);
    final realtime = chat.realtimeClientBuilder!();
    expect(realtime?.boundModule, 'hobbies');
    await realtime?.dispose();
    expect(chat.onBuyCoins, isNotNull);
    chat.onBuyCoins!();
    await tester.pumpAndSettle();
    expect(find.byType(CoinWalletScreen), findsOneWidget);
    session.setModuleAdmission(
      owner: session.backendSession!,
      module: 'hobbies',
      authorized: false,
    );
    expect(chat.realtimeClientBuilder!(), isNull);
    chat.onBuyCoins!();
    await tester.pumpAndSettle();
    expect(find.byType(CoinWalletScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());

    api.close();
    session.dispose();
  });

  testWidgets('HobbiesConnectionsRouteEntry shows accessDenied on 403', (
    tester,
  ) async {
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
      adapter: _TestAdapter((_) async => _jsonResponse(403, {'status': 403})),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HobbiesConnectionsRouteEntry(
          repositoryBuilder: () => HttpHobbiesCommunityRepository(
            sessionController: session,
            apiClient: api,
          ),
          onBackTap: () {},
          onTabSelected: (_) {},
          availableNavTabs: const {HobbiesNavTab.home},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('hobbies_connections_access_denied')),
      findsOneWidget,
    );
    api.close();
    session.dispose();
  });
}
