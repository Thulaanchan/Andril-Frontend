import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/common/chat/data/realtime/signalr_chat_hub_client.dart';
import 'package:andril_mobile/features/common/chat/presentation/navigation/group_chat_route_factory.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../shared_core/authentication/foundation_fakes.dart';

class _Source extends FakeSessionSource implements BackendSessionSource {
  _Source()
      : super(
          restored: const SessionEvent(
            SessionEventKind.initial,
            subject: 'group-chat-subject',
          ),
        );

  @override
  BackendCredential? get backendCredential => const BackendCredential(
        'group-chat-subject',
        'synthetic-group-chat-token',
        emailConfirmed: true,
      );

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

void main() {
  test('verified group chat builds a module-bound SignalR client', () async {
    final source = _Source();
    final session = SessionController(source);
    await session.start();
    final owner = session.backendSession;
    expect(owner, isNotNull);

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
      owner: owner!,
      boundModule: 'hobbies',
    );

    expect(client, isA<SignalRChatHubClient>());
    expect(client!.boundModule, 'hobbies');
    expect(client.isConnected, isFalse);
    expect(api.apiOrigin, Uri.parse('https://api.example.invalid'));
    await client.dispose();
    session.dispose();
  });

  test('verified group chat omits SignalR without a current credential', () async {
    final source = _Source();
    final session = SessionController(source);
    final missing = GroupChatRouteFactory.realtimeClientForVerifiedConversation(
      apiOrigin: Uri.parse('https://api.example.invalid'),
      session: session,
      owner: (subject: 'other-subject', epoch: 0),
      boundModule: 'learning',
    );
    expect(missing, isNull);
    session.dispose();
  });
}
