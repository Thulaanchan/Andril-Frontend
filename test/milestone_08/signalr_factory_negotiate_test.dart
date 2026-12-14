import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/common/chat/data/realtime/signalr_chat_hub_client.dart';
import 'package:andril_mobile/features/common/chat/presentation/navigation/group_chat_route_factory.dart';
import 'package:flutter_test/flutter_test.dart';

import '../shared_core/authentication/foundation_fakes.dart';

class _Source extends FakeSessionSource implements BackendSessionSource {
  _Source()
      : super(
          restored: const SessionEvent(
            SessionEventKind.initial,
            subject: 'negotiate-subject',
          ),
        );

  @override
  BackendCredential? get backendCredential => const BackendCredential(
        'negotiate-subject',
        'synthetic-token',
        emailConfirmed: true,
      );

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

void main() {
  test('verified conversation factory enables SignalR negotiate for ASP.NET Core hub',
      () async {
    final source = _Source();
    final session = SessionController(source);
    await session.start();
    final owner = session.backendSession!;
    final api = AndrilApiClient(
      AppConfig.fromValues(
        environment: 'testing',
        supabaseUrl: 'https://synthetic.supabase.co',
        publicKey: 'sb_publishable_synthetic',
        apiBaseUrl: 'https://api.example.invalid',
      ),
      session,
    );

    final client = GroupChatRouteFactory.realtimeClientForVerifiedConversation(
      apiOrigin: api.apiOrigin,
      session: session,
      owner: owner,
      boundModule: 'learning',
    );

    expect(client, isA<SignalRChatHubClient>());
    expect(client!.useNegotiate, isTrue);
    await client.dispose();
    session.dispose();
  });
}