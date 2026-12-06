import 'dart:convert';
import 'dart:io';

import 'package:andril_mobile/features/common/chat/data/realtime/signalr_chat_hub_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('SignalRChatHubClient fails closed when realtime is disabled or unauthenticated',
      () async {
    final disabled = SignalRChatHubClient(
      baseUri: Uri.parse('http://127.0.0.1:5080'),
      accessTokenProvider: () => 'token',
      realtimeEnabled: false,
    );
    await expectLater(disabled.connect(), throwsStateError);
    await disabled.dispose();

    final unauth = SignalRChatHubClient(
      baseUri: Uri.parse('http://127.0.0.1:5080'),
      accessTokenProvider: () => null,
    );
    await expectLater(unauth.connect(), throwsStateError);
    await unauth.dispose();
  });

  test('SignalRChatHubClient negotiates, connects, reconnects, and enforces module isolation',
      () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));

    String? receivedAuth;
    String? negotiatedId;
    var connectCount = 0;
    final invokedTargets = <String>[];

    server.listen((HttpRequest request) async {
      if (request.uri.path == '/hubs/chat/negotiate') {
        request.response.statusCode = HttpStatus.ok;
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode({'connectionToken': 'tok-123'}));
        await request.response.close();
        return;
      }
      if (request.uri.path != '/hubs/chat') {
        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
        return;
      }
      connectCount++;
      receivedAuth = request.headers.value(HttpHeaders.authorizationHeader);
      negotiatedId = request.uri.queryParameters['id'];
      final socket = await WebSocketTransformer.upgrade(request);
      var handshaked = false;
      socket.listen((Object? raw) {
        final chunks = (raw as String).split('\u001e');
        for (final chunk in chunks) {
          if (chunk.isEmpty) continue;
          final frame = jsonDecode(chunk) as Map<String, Object?>;
          if (!handshaked) {
            handshaked = true;
            socket.add('${jsonEncode(<String, Object?>{})}\u001e');
            continue;
          }
          if (frame['type'] == 1) {
            final target = frame['target'] as String;
            final invocationId = frame['invocationId'] as String;
            invokedTargets.add(target);
            socket.add(
              '${jsonEncode({
                'type': 3,
                'invocationId': invocationId,
                'result': null,
              })}\u001e',
            );
            if (target == 'SendMessage') {
              socket.add(
                '${jsonEncode({
                  'type': 1,
                  'target': 'MessageCreated',
                  'arguments': [
                    {'text': 'hello signalr'}
                  ],
                })}\u001e',
              );
            }
          }
        }
      });
    });

    final client = SignalRChatHubClient(
      baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
      accessTokenProvider: () => 'jwt-abc',
      useNegotiate: true,
      boundModule: 'social',
    );
    addTearDown(client.dispose);

    final eventFuture = client.events.first;
    await client.connect();
    expect(client.isConnected, isTrue);
    expect(receivedAuth, 'Bearer jwt-abc');
    expect(negotiatedId, 'tok-123');

    await client.joinConversation('social', '11111111-1111-4111-8111-111111111111');
    await client.sendMessage('social', '11111111-1111-4111-8111-111111111111', 'hello signalr');

    final event = await eventFuture;
    expect(invokedTargets, ['JoinConversation', 'SendMessage']);
    expect(event.target, 'MessageCreated');

    await client.reconnect();
    expect(connectCount, 2);
    expect(client.isConnected, isTrue);

    await client.assertModuleActive('hobbies');
    expect(client.isConnected, isFalse);
  });
}
